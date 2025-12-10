import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';

import '../models/company.dart';
import '../logic/kmeans.dart';
import '../utils/excel_helper.dart';
import 'cluster_painter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Company> data = [];
  List<int> labels = [];
  List<List<double>> centers = [];
  bool running = false;
  bool _dragging = false;
  String status = 'Готовий до роботи';
  int selectedK = 3;
  int? _selectedCluster;


  Future<void> _loadFile(String path) async {
    setState(() => status = 'Читання Excel...');
    try {
      final loaded = await ExcelHelper.readExcel(path);
      setState(() {
        data = loaded;
        labels = [];
        centers = [];
        _selectedCluster = null;
        status = 'Завантажено ${loaded.length} об\'єктів.';
      });
    } catch (e) {
      setState(() => status = 'Помилка: $e');
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom, allowedExtensions: ['xlsx'],
    );
    if (result != null && result.files.single.path != null) {
      _loadFile(result.files.single.path!);
    }
  }

  Future<void> _runKMeans() async {
    if (data.isEmpty) return;
    setState(() {
      running = true;
      status = 'Кластеризація...';
      _selectedCluster = null;
    });
    try {
      final X = normalizeData(data);

      final result = await compute(runKMeansCompute, {'X': X, 'k': selectedK});
      setState(() {
        labels = (result['labels'] as List).cast<int>();
        centers = (result['centers'] as List).map((e) => (e as List).cast<double>()).toList();
        running = false;
        status = 'Успішно! Розділено на $selectedK ';
      });
    } catch (e) {
      setState(() { running = false; status = 'Помилка: $e'; });
    }
  }

  Future<void> _export() async {
    if (labels.isEmpty) return;
    final path = await ExcelHelper.saveResults(data, labels);
    if (path != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Збережено: $path')));
    }
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [Icon(Icons.info_outline, color: Colors.blue), SizedBox(width: 10), Text("Про систему")]),
        content: const SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Аналітична система 'CТА'", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                SizedBox(height: 10),
                Text("Призначення:", style: TextStyle(fontWeight: FontWeight.bold)),
                Text("Система призначена для автоматичного групування транспортних підприємств за схожими ознаками."),
                Divider(),
                Text("Алгоритм: K-Means", style: TextStyle(fontWeight: FontWeight.bold)),
                Text("Розбиває об'єкти на 'K' кластерів, мінімізуючи сумарну відстань до центрів. Використовує нормалізовані дані."),
                SizedBox(height: 10),
                Text("Вхідні параметри:", style: TextStyle(fontWeight: FontWeight.bold)),
                Text("• Географічна широта (Lat)\n• Географічна довгота (Lon)\n• Розмір автопарку (Vehicles)"),
                SizedBox(height: 10),
                Text("Застосування:", style: TextStyle(fontWeight: FontWeight.bold)),
                Text("Виявлення транспортних хабів та оцінка рівномірності покриття."),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Зрозуміло"))],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {

    // Фільтрація даних
    final List<MapEntry<int, Company>> indexedData = data.asMap().entries.toList();

    final List<MapEntry<int, Company>> filteredData = indexedData.where((entry) {
      if (labels.isEmpty) return true;
      final index = entry.key;
      if (index >= labels.length) return true;

      final cluster = labels[index];
      if (_selectedCluster == null) return true;

      return cluster == _selectedCluster;

    }).toList();

    // Створення опцій для Dropdown
    final List<int?> clusterOptions = [null];
    if (labels.isNotEmpty) {
      clusterOptions.addAll(labels.toSet().toList()..sort());
    }

    return DropTarget(
      onDragDone: (detail) { if (detail.files.isNotEmpty) _loadFile(detail.files.first.path); },
      onDragEntered: (_) => setState(() => _dragging = true),
      onDragExited: (_) => setState(() => _dragging = false),
      child: Scaffold(
        body: Row(
          children: [

            Container(
              width: 280,
              color: Colors.blueGrey.shade50,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("C Т А", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.blueGrey)),
                  const Text("City Transport Analysis", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 40),

                  // Кнопки файлів
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _pickFile,
                      icon: const Icon(Icons.folder_open),
                      label: const Text("Відкрити Excel"),
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(18), alignment: Alignment.centerLeft),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: labels.isEmpty ? null : _export,
                      icon: const Icon(Icons.save_alt),
                      label: const Text("Експорт звіту"),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(18), alignment: Alignment.centerLeft),
                    ),
                  ),

                  const SizedBox(height: 40),
                  const Text("Налаштування:", style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),

                  // Вибір К
                  DropdownButtonFormField<int>(
                    value: selectedK,
                    decoration: const InputDecoration(labelText: "Кількість кластерів", border: OutlineInputBorder()),
                    items: [2, 3, 4, 5, 6, 7, 8].map((k) => DropdownMenuItem(value: k, child: Text("$k "))).toList(),
                    onChanged: (v) => setState(() => selectedK = v!),
                  ),
                  const SizedBox(height: 20),

                  // Кнопка Запуску
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: (running || data.isEmpty) ? null : _runKMeans,
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 20), backgroundColor: Colors.indigo),
                      child: running
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text("АНАЛІЗУВАТИ", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),

                  const Spacer(),
                  // Кнопка Інфо
                  TextButton.icon(
                    onPressed: _showInfoDialog,
                    icon: const Icon(Icons.info_outline, size: 20),
                    label: const Text("Про алгоритм"),
                    style: TextButton.styleFrom(foregroundColor: Colors.grey),
                  ),
                ],
              ),
            ),


            Expanded(
              child: Container(
                color: _dragging ? Colors.indigo.withOpacity(0.1) : Colors.white,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Статус бар
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          Icon(Icons.analytics, color: Colors.indigo.shade400),
                          const SizedBox(width: 10),
                          Text(status, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),


                    Expanded(
                      child: Row(
                        children: [

                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: const Text(
                                        "Вхідні дані та результати",
                                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 150,
                                      child: DropdownButtonFormField<int?>(
                                        value: _selectedCluster,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: "Фільтр",
                                          border: OutlineInputBorder(),
                                          isDense: true,
                                        ),
                                        items: clusterOptions.map((k) {
                                          return DropdownMenuItem<int?>(
                                            value: k,
                                            child: Text(k == null ? "Всі (${data.length})" : "Кл. №$k"),
                                          );
                                        }).toList(),
                                        onChanged: labels.isEmpty
                                            ? null
                                            : (v) => setState(() => _selectedCluster = v),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Expanded(
                                  child: data.isEmpty
                                      ? Center(child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.upload_file, size: 64, color: Colors.grey.shade300),
                                      const Text("Перетягніть файл сюди", style: TextStyle(color: Colors.grey))
                                    ],
                                  ))
                                      : Card(
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(side: BorderSide(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8)),
                                    child: ListView.separated(
                                      itemCount: filteredData.length,
                                      separatorBuilder: (_,__) => const Divider(height: 1),
                                      itemBuilder: (ctx, i) {
                                        final entry = filteredData[i];
                                        final originalIndex = entry.key;
                                        final company = entry.value;

                                        final cluster = labels.length > originalIndex ? labels[originalIndex] : -1;

                                        return ListTile(
                                          leading: CircleAvatar(
                                            backgroundColor: cluster >= 0 ? Colors.primaries[cluster % Colors.primaries.length] : Colors.grey.shade300,
                                            child: Text(cluster >= 0 ? '$cluster' : '-', style: const TextStyle(color: Colors.white)),
                                          ),
                                          title: Text(company.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                                          subtitle: Text("Автопарк: ${company.numVehicles.toInt()} од. | Група №$cluster"),
                                          trailing: Text('Lat/Lon: ${company.lat.toStringAsFixed(3)} / ${company.lon.toStringAsFixed(3)}'),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text('Знайдено елементів: ${filteredData.length}'),
                                )
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),

                          // (Scatter Plot)
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text("Карта розподілу", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 10),
                                Expanded(
                                  child: ClusterChart(data: data, labels: labels, centers: centers),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}