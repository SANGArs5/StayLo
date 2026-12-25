import 'package:flutter/material.dart';

/// Opens a responsive date picker styled for StayLo.
///
/// Guaranteed to never clip the bottom [Cancel] and [Save] action buttons,
/// even on short viewports, narrow Chrome windows, or mobile keyboards,
/// by wrapping the dialog in a scrollable, proportionally-scaling container.
Future<DateTime?> showStayLoDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String confirmText = 'Save',
  String cancelText = 'Cancel',
  String? helpText,
  DatePickerMode initialDatePickerMode = DatePickerMode.day,
}) async {
  // Clamp initialDate within valid range [firstDate, lastDate]
  DateTime clampedInitial = initialDate;
  if (clampedInitial.isBefore(firstDate)) clampedInitial = firstDate;
  if (clampedInitial.isAfter(lastDate)) clampedInitial = lastDate;

  return showDatePicker(
    context: context,
    initialDate: clampedInitial,
    firstDate: firstDate,
    lastDate: lastDate,
    confirmText: confirmText,
    cancelText: cancelText,
    helpText: helpText,
    initialDatePickerMode: initialDatePickerMode,
    builder: (BuildContext dialogContext, Widget? child) {
      final mq = MediaQuery.of(dialogContext);

      return Theme(
        data: Theme.of(dialogContext).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF009FD6),
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: Color(0xFF1E293B),
          ),
          datePickerTheme: DatePickerThemeData(
            headerBackgroundColor: const Color(0xFF009FD6),
            headerForegroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24.0),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF009FD6),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
              ),
            ),
          ),
        ),
        child: MediaQuery(
          // Keep text scaler clamped so excessive system font scales do not clip
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.1,
            ),
          ),
          child: AnimatedPadding(
            padding: mq.viewInsets,
            duration: const Duration(milliseconds: 100),
            curve: Curves.decelerate,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: mq.size.height * 0.94,
                  maxWidth: mq.size.width * 0.94,
                ),
                child: SingleChildScrollView(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
