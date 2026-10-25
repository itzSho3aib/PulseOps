import 'package:flutter/foundation.dart';

/// Compiled into the binary but only enabled for local development/Staging
/// or an explicit trial build:
///
///   flutter build ... --dart-define=PULSEOPS_TRIAL=true
///
/// Production builds must omit the define, which keeps the trial accounts
/// out of the visible login flow.
const bool kTrialBuild = bool.fromEnvironment('PULSEOPS_TRIAL');

bool get showTrialAccess => kDebugMode || kProfileMode || kTrialBuild;
