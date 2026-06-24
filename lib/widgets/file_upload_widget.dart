import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FileUploadWidget extends StatefulWidget {
  const FileUploadWidget({Key? key}) : super(key: key);

  @override
  State<FileUploadWidget> createState() => _FileUploadWidgetState();
}

class _FileUploadWidgetState extends State<FileUploadWidget> {
  String? _uploadStatus;

  Future<void> pickAndUploadFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      final fileBytes = file.bytes;
      final fileName = file.name;

      if (fileBytes != null) {
        try {
          await Supabase.instance.client.storage
              .from('submissions')
              .uploadBinary(
                'uploads/$fileName',
                fileBytes,
                fileOptions: const FileOptions(upsert: true),
              );
          setState(() {
            _uploadStatus = 'Upload successful!';
          });
        } catch (e) {
          setState(() {
            _uploadStatus = 'Upload failed: $e';
          });
        }
      } else {
        setState(() {
          _uploadStatus = 'No file data found.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ElevatedButton(
          onPressed: pickAndUploadFile,
          child: const Text('Pick and Upload File'),
        ),
        if (_uploadStatus != null) ...[
          const SizedBox(height: 16),
          Text(_uploadStatus!),
        ],
      ],
    );
  }
}
