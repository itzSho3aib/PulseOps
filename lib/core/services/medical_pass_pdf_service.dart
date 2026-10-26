import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../features/appointments/models/appointment_model.dart';

class MedicalPassPdfService {
  MedicalPassPdfService._();
  static final MedicalPassPdfService instance = MedicalPassPdfService._();

  /// Generate and print/export an official Medical Pass / Prescription document
  Future<void> exportAndPrintPass({
    required AppointmentModel appointment,
    required bool isArabic,
    String patientName = 'المريض الكريم',
  }) async {
    final pdf = pw.Document();

    // Load bundled Arabic or fallback font
    final fontData = await rootBundle.load('assets/fonts/NotoSansArabic-600.ttf');
    final ttfFont = pw.Font.ttf(fontData);

    final regularFontData = await rootBundle.load('assets/fonts/NotoSansArabic-400.ttf');
    final ttfRegular = pw.Font.ttf(regularFontData);

    final clinicRoom = appointment.clinicRoom.isNotEmpty ? appointment.clinicRoom : '304';
    final ticketNum = appointment.ticketNumber ?? 'A-102';
    final doctorName = appointment.getLocalizedDoctorName(isArabic);
    final departmentName = appointment.getLocalizedDepartment(isArabic);
    final hospitalName = appointment.getLocalizedHospitalName(isArabic);
    final dateStr = '${appointment.dateTime.year}/${appointment.dateTime.month}/${appointment.dateTime.day}';
    final timeStr = '${appointment.dateTime.hour}:${appointment.dateTime.minute.toString().padLeft(2, "0")}';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        theme: pw.ThemeData.withFont(base: ttfFont, bold: ttfFont),
        build: (pw.Context context) {
          return pw.Directionality(
            textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
            child: pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.teal, width: 2),
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Header Banner
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            hospitalName,
                            style: pw.TextStyle(
                              font: ttfFont,
                              fontSize: 18,
                              color: PdfColors.teal800,
                            ),
                          ),
                          pw.Text(
                            isArabic ? 'تذكرة الحضور والعيادات الخارجية المعتمدة' : 'Official Outpatient Medical Pass',
                            style: pw.TextStyle(
                              font: ttfRegular,
                              fontSize: 10,
                              color: PdfColors.grey700,
                            ),
                          ),
                        ],
                      ),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.teal50,
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Text(
                          'PulseOps Digital',
                          style: pw.TextStyle(
                            font: ttfFont,
                            fontSize: 10,
                            color: PdfColors.teal700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  pw.Divider(color: PdfColors.teal100, thickness: 1.5, height: 20),

                  // Ticket Box
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                      children: [
                        pw.Column(
                          children: [
                            pw.Text(
                              isArabic ? 'رقم التذكرة' : 'Ticket #',
                              style: pw.TextStyle(font: ttfRegular, fontSize: 10, color: PdfColors.grey600),
                            ),
                            pw.Text(
                              ticketNum,
                              style: pw.TextStyle(font: ttfFont, fontSize: 22, color: PdfColors.teal900),
                            ),
                          ],
                        ),
                        pw.Column(
                          children: [
                            pw.Text(
                              isArabic ? 'العيادة / الغرفة' : 'Room',
                              style: pw.TextStyle(font: ttfRegular, fontSize: 10, color: PdfColors.grey600),
                            ),
                            pw.Text(
                              clinicRoom,
                              style: pw.TextStyle(font: ttfFont, fontSize: 20, color: PdfColors.grey800),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 14),

                  // Details Grid
                  pw.Text(
                    '${isArabic ? "اسم المريض" : "Patient"}: $patientName',
                    style: pw.TextStyle(font: ttfFont, fontSize: 12),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    '${isArabic ? "الطبيب المعالج" : "Doctor"}: $doctorName',
                    style: pw.TextStyle(font: ttfFont, fontSize: 12),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    '${isArabic ? "التخصص والعيادة" : "Department"}: $departmentName',
                    style: pw.TextStyle(font: ttfFont, fontSize: 12),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    '${isArabic ? "الموعد المقدر" : "Time"}: $dateStr • $timeStr',
                    style: pw.TextStyle(font: ttfFont, fontSize: 12),
                  ),

                  pw.Spacer(),

                  // Verification Barcode representation
                  pw.Center(
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.code128(),
                      data: appointment.id.isNotEmpty ? appointment.id : 'PULSE-PASS-2026',
                      width: 180,
                      height: 45,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Center(
                    child: pw.Text(
                      isArabic
                          ? 'امسح الرمز ضوئياً عند جهاز الخدمة الذاتية أو الاستقبال لتسجيل الوصول الفوري.'
                          : 'Scan this code at the reception kiosk to instantly confirm your arrival.',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(font: ttfRegular, fontSize: 8.5, color: PdfColors.grey600),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'PulseOps_Pass_${appointment.id}.pdf',
    );
  }
}
