import importlib
from collections import Counter


def _seed_module():
    return importlib.import_module("app.seed.__main__")


def test_every_hospital_department_has_two_doctors():
    seed = _seed_module()
    specs = seed._doctor_specs()
    counts = Counter((hospital, department) for hospital, _name, department, _title, _minutes in specs)

    assert len(seed.HOSPITALS) >= 6
    assert len(specs) == len(seed.HOSPITALS) * len(seed.DEPARTMENTS) * 2
    assert min(counts.values()) == 2
    assert max(counts.values()) == 2


def test_generated_doctor_names_are_unique():
    seed = _seed_module()
    names = [name for _hospital, name, _department, _title, _minutes in seed._doctor_specs()]
    assert len(names) == len(set(names))
