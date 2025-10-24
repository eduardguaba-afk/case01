import 'dart:io';
import 'package:flutter/foundation.dart'; // For debugPrint
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';

Future<void> exportToExcelWithSyncfusion(
    List<Map<String, dynamic>> data, String fileName) async {
  debugPrint("--- Export function started ---");
  try {
    debugPrint("Original data list type: ${data.runtimeType}");

    // Alternative way to create a mutable copy, using the spread operator.
    final List<Map<String, dynamic>> mutableData = [...data];
    debugPrint("Mutable copy created. Type: ${mutableData.runtimeType}");

    if (mutableData.isEmpty) {
      debugPrint("Data is empty, exiting.");
      return;
    }

    debugPrint("Creating workbook...");
    // Create a new Excel document with 0 worksheets.
    final xlsio.Workbook workbook = xlsio.Workbook(0);
    // Add a new worksheet and access it.
    final xlsio.Worksheet sheet = workbook.worksheets.addWithName('reporte');
    debugPrint("Workbook and sheet created.");

    // Add header row
    debugPrint("Adding headers...");
    List<String> headers = mutableData.first.keys.toList();
    for (int i = 0; i < headers.length; i++) {
      sheet.getRangeByIndex(1, i + 1).setText(headers[i]);
    }

    // Add data rows
    debugPrint("Adding data rows...");
    for (int i = 0; i < mutableData.length; i++) {
      Map<String, dynamic> row = mutableData[i];
      for (int j = 0; j < headers.length; j++) {
        String key = headers[j];
        sheet.getRangeByIndex(i + 2, j + 1).setText(row[key]?.toString() ?? '');
      }
    }
    debugPrint("Data added.");

    // Save the workbook to a list of bytes.
    debugPrint("Saving workbook...");
    final List<int> bytes = workbook.saveSync();

    // Dispose the workbook to release resources.
    workbook.dispose();
    debugPrint("Workbook saved and disposed.");

    // Get the application's documents directory.
    debugPrint("Getting save directory...");
    final Directory directory = await getApplicationDocumentsDirectory();
    final String path = directory.path;
    final File file = File('$path/$fileName.xlsx');

    // Write the bytes to the file.
    debugPrint("Writing file...");
    await file.writeAsBytes(bytes, flush: true);

    // Open the file.
    debugPrint("Opening file: ${file.path}");
    await OpenFile.open(file.path);
  } catch (e, s) {
    debugPrint("--- ERROR IN EXPORT FUNCTION ---");
    debugPrint("Error: $e");
    debugPrint("Stack Trace: $s");
  } finally {
    debugPrint("--- Export function finished ---");
  }
}
