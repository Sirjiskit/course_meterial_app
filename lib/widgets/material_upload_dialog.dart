import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

/// Returns a map with `file` (PlatformFile) and `title` (String)
Future<Map<String, dynamic>?> showMaterialUploadSheet(BuildContext context) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const _MaterialUploadSheet(),
  );
}

class _MaterialUploadSheet extends StatefulWidget {
  const _MaterialUploadSheet();

  @override
  State<_MaterialUploadSheet> createState() => _MaterialUploadSheetState();
}

class _MaterialUploadSheetState extends State<_MaterialUploadSheet> {
  PlatformFile? selectedFile;
  final _titleController = TextEditingController();

  bool get isValid =>
      selectedFile != null && _titleController.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 20,
        bottom: bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // drag handle
          Center(
            child: Container(
              height: 4,
              width: 40,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Text(
            'Upload Material',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          // title input
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Material Title',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),

          // file picker
          OutlinedButton.icon(
            icon: const Icon(Icons.attach_file),
            label: const Text('Choose File'),
            onPressed: () async {
              final result = await FilePicker.platform.pickFiles();
              if (result != null && result.files.isNotEmpty) {
                setState(() => selectedFile = result.files.single);
              }
            },
          ),

          if (selectedFile != null) ...[
            const SizedBox(height: 8),
            Text(
              'Selected: ${selectedFile!.name}',
              style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
              overflow: TextOverflow.ellipsis,
            ),
          ],

          const SizedBox(height: 20),

          // upload button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              backgroundColor: isValid
                  ? Theme.of(context).primaryColor
                  : Colors.grey,
            ),
            onPressed: isValid
                ? () => Navigator.pop(context, {
                    'file': selectedFile, // ✅ return PlatformFile
                    'title': _titleController.text.trim(),
                  })
                : null,
            child: const Text('Upload'),
          ),
        ],
      ),
    );
  }
}
