import 'dart:io';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import '../models/company.dart';

class ExcelHelper {


  static Future<List<Company>> readExcel(String path) async {
    var bytes = File(path).readAsBytesSync();
    var excel = Excel.decodeBytes(bytes);

    final List<Company> loaded = [];


    for (var table in excel.tables.keys) {
      var sheet = excel.tables[table];
      if (sheet == null) continue;


      bool first = true;
      for (var row in sheet.rows) {
        if (first) { first = false; continue; }
        if (row.length < 5) continue;

        try {

          final id = row[0]?.value.toString() ?? '';
          final name = row[1]?.value.toString() ?? '';
          final lat = double.tryParse(row[2]?.value.toString() ?? '0') ?? 0.0;
          final lon = double.tryParse(row[3]?.value.toString() ?? '0') ?? 0.0;
          final nv = double.tryParse(row[4]?.value.toString() ?? '0') ?? 0.0;

          loaded.add(Company(id, name, lat, lon, nv));
        } catch (e) {
          print("Row error: $e");
        }
      }
      break;
    }
    return loaded;
  }


  static Future<String?> saveResults(List<Company> data, List<int> labels) async {

    String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Зберегти результат',
        fileName: 'kmeans_result.xlsx',
        allowedExtensions: ['xlsx'],
        type: FileType.custom
    );

    if (outputFile == null) return null;

    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Sheet1'];


    sheetObject.appendRow([
      TextCellValue('ID'),
      TextCellValue('Name'),
      TextCellValue('Lat'),
      TextCellValue('Lon'),
      TextCellValue('Vehicles'),
      TextCellValue('Cluster')
    ]);

    for (int i = 0; i < data.length; i++) {
      final c = data[i];
      final cluster = (labels.length > i) ? labels[i] : -1;
      sheetObject.appendRow([
        TextCellValue(c.id),
        TextCellValue(c.name),
        DoubleCellValue(c.lat),
        DoubleCellValue(c.lon),
        DoubleCellValue(c.numVehicles),
        IntCellValue(cluster),
      ]);
    }

    var fileBytes = excel.save();
    File(outputFile).createSync(recursive: true);
    File(outputFile).writeAsBytesSync(fileBytes!);

    return outputFile;
  }
}