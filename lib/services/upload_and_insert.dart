import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

Future<void> uploadFileAndInsertMetadata(BuildContext context) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please log in to upload files.')),
    );
    return;
  }

  final result = await FilePicker.platform.pickFiles();
  if (result == null || result.files.isEmpty) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('No file selected.')));
    return;
  }
  final file = result.files.first;
  final fileBytes = file.bytes;
  final fileName = file.name;

  final filePath = 'uploads/$fileName';
  final storageResponse = await Supabase.instance.client.storage
      .from('submissions')
      .uploadBinary(
        filePath,
        fileBytes!,
        fileOptions: const FileOptions(upsert: true),
      );

  if (storageResponse.isNotEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Storage upload error: $storageResponse')),
    );
    return;
  }

  final publicUrl = Supabase.instance.client.storage
      .from('submissions')
      .getPublicUrl(filePath);

  final insertResponse = await Supabase.instance.client
      .from('materials')
      .insert({'title': fileName, 'fileurl': publicUrl, 'user_id': user.id});

  if (insertResponse.error != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Insert error: ${insertResponse.error!.message}')),
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('File uploaded and metadata inserted!')),
    );
  }
}
