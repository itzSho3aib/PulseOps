"""No-show prediction: a real scikit-learn model trained on appointment history
in the database (seeded with synthetic historical patterns for demos).

The model is honest about what it is: an operational estimate, not a medical one.
"""
import logging
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional

import joblib
import numpy as np
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import GradientBoostingClassifier
from sklearn.metrics import roc_auc_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

from app.core.config import get_settings

logger = logging.getLogger("pulseops.ml")

MODEL_NAME = "no_show"
ARTIFACT_NAME = "no_show_gradient_boosting.joblib"
MODEL_VERSION = "gb-1.0.0"

FEATURES_NUMERIC = ["age", "lead_time_days", "hour", "previous_no_shows", "previous_cancellations"]
FEATURES_CATEGORIC = ["department_code", "weekday", "insurance_type", "reminder_sent", "gender"]

_MODEL_CACHE = None


def artifact_path() -> Path:
    return Path(get_settings().upload_dir).parent / "ml_artifacts" / ARTIFACT_NAME


def load_model():
    global _MODEL_CACHE
    if _MODEL_CACHE is not None:
        return _MODEL_CACHE
    path = artifact_path()
    if not path.exists():
        return None
    try:
        _MODEL_CACHE = joblib.load(path)
        return _MODEL_CACHE
    except Exception as e:  # noqa: BLE001
        logger.warning("Failed to load no-show model: %s", e)
        return None


def build_frame(rows: list) -> pd.DataFrame:
    return pd.DataFrame(rows)


def train_from_dataframe(df: pd.DataFrame) -> dict:
    """df columns: age, lead_time_days, hour, previous_no_shows, previous_cancellations,
    department_code, weekday, insurance_type, reminder_sent, gender, no_show"""
    if df.empty or df["no_show"].nunique() < 2:
        return {"error": "Not enough labelled history to train (need both outcomes)."}

    y = df["no_show"].astype(int)
    X = df[FEATURES_NUMERIC + FEATURES_CATEGORIC].copy()

    preprocessor = ColumnTransformer([
        ("num", StandardScaler(), FEATURES_NUMERIC),
        ("cat", OneHotEncoder(handle_unknown="ignore"), FEATURES_CATEGORIC),
    ])
    pipeline = Pipeline([
        ("preprocess", preprocessor),
        ("clf", GradientBoostingClassifier(n_estimators=200, max_depth=3, learning_rate=0.08, random_state=42)),
    ])

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )
    pipeline.fit(X_train, y_train)
    metrics = {"test_roc_auc": round(float(roc_auc_score(y_test, pipeline.predict_proba(X_test)[:, 1])), 4),
               "train_rows": int(len(df))}

    path = artifact_path()
    path.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(pipeline, path)
    global _MODEL_CACHE
    _MODEL_CACHE = pipeline

    return metrics


def history_query(db) -> pd.DataFrame:
    """Builds the training frame from appointment history joined with patient data."""
    from sqlalchemy import text as sql_text
    query = sql_text("""
        SELECT
            CASE WHEN p.date_of_birth IS NULL THEN 35
                 ELSE EXTRACT(YEAR FROM AGE(a.appointment_date, p.date_of_birth)) END AS age,
            EXTRACT(DAY FROM (a.appointment_date + a.start_time::time
                              - (a.created_at::date + a.created_at::time)))::int AS lead_time_days,
            EXTRACT(HOUR FROM a.start_time)::int AS hour,
            COALESCE(hist.prev_no_shows, 0) AS previous_no_shows,
            COALESCE(hist.prev_cancels, 0) AS previous_cancellations,
            d.code AS department_code,
            EXTRACT(DOW FROM a.appointment_date)::int AS weekday,
            COALESCE(NULLIF(p.insurance_provider, ''), 'self_pay') AS insurance_type,
            1 AS reminder_sent,
            COALESCE(p.gender, 'unknown') AS gender,
            CASE WHEN a.status = 'NO_SHOW' THEN 1 ELSE 0 END AS no_show
        FROM appointments a
        JOIN patients p ON p.id = a.patient_id
        JOIN doctors doc ON doc.id = a.doctor_id
        JOIN departments d ON d.id = a.department_id
        LEFT JOIN LATERAL (
            SELECT
                COUNT(*) FILTER (WHERE h.status = 'NO_SHOW') AS prev_no_shows,
                COUNT(*) FILTER (WHERE h.status = 'CANCELLED') AS prev_cancels
            FROM appointments h
            WHERE h.patient_id = a.patient_id AND h.id < a.id
        ) hist ON TRUE
        WHERE a.status IN ('NO_SHOW', 'COMPLETED', 'CANCELLED')
          AND a.created_at < a.appointment_date + a.start_time::time
    """)
    rows = db.execute(query).mappings().all()
    return pd.DataFrame([dict(r) for r in rows])


def _default_row() -> dict:
    return {
        "age": 35, "lead_time_days": 3, "hour": 10,
        "previous_no_shows": 0, "previous_cancellations": 0,
        "department_code": "GEN", "weekday": datetime.now(timezone.utc).weekday(),
        "insurance_type": "self_pay", "reminder_sent": 1, "gender": "unknown",
    }


def predict_appointment(db, appointment) -> Optional[dict]:
    model = load_model()
    if model is None:
        return None
    try:
        patient = appointment.patient
        age = 35
        if patient.date_of_birth:
            age = appointment.appointment_date.year - patient.date_of_birth.year
        history = db.execute(
            __import__("sqlalchemy").text(
                "SELECT COUNT(*) FILTER (WHERE status='NO_SHOW') AS ns, "
                "COUNT(*) FILTER (WHERE status='CANCELLED') AS cx "
                "FROM appointments WHERE patient_id=:pid AND id <> :aid "
                "AND status IN ('NO_SHOW','CANCELLED')"
            ),
            {"pid": str(patient.id), "aid": str(appointment.id)},
        ).mappings().first()

        row = _default_row()
        row.update({
            "age": age,
            "lead_time_days": max(0, (appointment.appointment_date - appointment.created_at.date()).days),
            "hour": appointment.start_time.hour,
            "previous_no_shows": int(history["ns"] if history else 0),
            "previous_cancellations": int(history["cx"] if history else 0),
            "weekday": appointment.appointment_date.weekday(),
            "insurance_type": (patient.insurance_provider or "self_pay").strip() or "self_pay",
            "gender": patient.gender or "unknown",
        })
        from sqlalchemy import text as sql_text
        dep = db.execute(sql_text("SELECT code FROM departments WHERE id=:d"),
                         {"d": str(appointment.department_id)}).first()
        row["department_code"] = dep[0] if dep else "GEN"

        df = pd.DataFrame([row])
        probability = float(model.predict_proba(df)[0][1])
        return {"probability": round(probability, 4), "features": row,
                "model_version": MODEL_VERSION}
    except Exception as e:  # noqa: BLE001
        logger.warning("No-show prediction failed: %s", e)
        return None


def explain_factors(features: dict, probability: float) -> list:
    """Basic explanatory factors from transparent heuristics on the same features
    the model uses — labeled clearly as operational indicators."""
    factors = []
    if features.get("previous_no_shows", 0) >= 2:
        factors.append({"feature": "previous_no_shows", "description": "Previous no-shows",
                        "direction": "increases", "impact": min(0.9, 0.25 * features["previous_no_shows"])})
    if features.get("lead_time_days", 0) >= 14:
        factors.append({"feature": "lead_time_days", "description": "Booked far in advance",
                        "direction": "increases", "impact": 0.35})
    elif features.get("lead_time_days", 0) <= 1:
        factors.append({"feature": "lead_time_days", "description": "Booked same day or next day",
                        "direction": "decreases", "impact": 0.2})
    if features.get("hour", 10) in (16, 17):
        factors.append({"feature": "hour", "description": "Late afternoon slot",
                        "direction": "increases", "impact": 0.25})
    if features.get("reminder_sent", 0) == 0:
        factors.append({"feature": "reminder_sent", "description": "No reminder sent",
                        "direction": "increases", "impact": 0.3})
    if features.get("age", 35) < 25:
        factors.append({"feature": "age", "description": "Younger patients historically no-show more",
                        "direction": "increases", "impact": 0.15})
    return factors
