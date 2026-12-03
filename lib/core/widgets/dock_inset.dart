import 'package:flutter/widgets.dart';

/// Bottom space a scrollable page body needs so its last row can be scrolled
/// fully above the floating dock (the shell extends the body under the dock,
/// so the inherited bottom padding already includes the dock and the phone's
/// bottom inset). Zero where there is no dock (desktop).
double dockInset(BuildContext context) => MediaQuery.paddingOf(context).bottom + 78;
