import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const ScannerApp());

class ScannerApp extends StatelessWidget {
  const ScannerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'My Scanner',
        theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<File> _files = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/scans');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<void> _load() async {
    final d = await _dir();
    final list = d
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.pdf'))
        .toList()
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    setState(() => _files = list);
  }

  Future<void> _scan() async {
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormat: DocumentFormat.pdf,
        mode: ScannerMode.full,
        pageLimit: 50,
        isGalleryImport: true,
      ),
    );
    try {
      final result = await scanner.scanDocument();
      final pdf = result.pdf;
      if (pdf != null) {
        final d = await _dir();
        final name = 'Scan_${DateTime.now().millisecondsSinceEpoch}.pdf';
        await File(pdf.uri.replaceFirst('file://', '')).copy('${d.path}/$name');
        await _load();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Scan cancelled or failed: $e')));
    } finally {
      scanner.close();
    }
  }

  Future<void> _delete(File f) async {
    await f.delete();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Scanner')),
      body: _files.isEmpty
          ? const Center(child: Text('No scans yet. Tap Scan.'))
          : ListView.builder(
              itemCount: _files.length,
              itemBuilder: (_, i) {
                final f = _files[i];
                final name = f.path.split('/').last;
                return ListTile(
                  leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                  title: Text(name),
                  subtitle: Text(
                      '${(f.lengthSync() / 1024).toStringAsFixed(0)} KB'),
                  onTap: () => OpenFilex.open(f.path),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(f),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _scan,
        icon: const Icon(Icons.document_scanner),
        label: const Text('Scan'),
      ),
    );
  }
}
