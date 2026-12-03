import 'package:flutter/widgets.dart';

/// Bottom space a scrollable page body needs so its last row can be scrolled
/// fully above the floating dock.
///
/// The shell puts the dock under the body (`extendBody`), so the inherited
/// bottom padding already contains the dock height plus the phone's bottom
/// inset. Only a few pixels of breathing room are added on top - adding the
/// dock height again here would push every page body up by a whole dock.
double dockInset(BuildContext context) => MediaQuery.paddingOf(context).bottom + 8;
