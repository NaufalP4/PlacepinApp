import 'dart:typed_data';  // PERBAIKAN: Fix typo dari typed_uints ke typed_data

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';  // PERBAIKAN: Import ini untuk FileOptions
import 'package:placepin_app/models/pin.dart';
import 'package:placepin_app/services/supabase_service.dart';

class EditPinScreen extends StatefulWidget {
  final Pin pin;
  const EditPinScreen({super.key, required this.pin});

  @override
  State<EditPinScreen> createState() => _EditPinScreenState();
}

class _EditPinScreenState extends State<EditPinScreen> {
  XFile? _newImage;
  Uint8List? _newImageBytes;  // Sekarang terdeteksi karena import benar
  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.pin.title);
    _descCtrl = TextEditingController(text: widget.pin.description ?? '');
  }

  Future<void> _pickNewImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _newImage = picked;
        _newImageBytes = bytes;
      });
    }
  }

  Future<void> _updatePin() async {
    if (_titleCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title wajib diisi')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final userId = SupabaseService().currentUserId;
    if (userId != widget.pin.userId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kamu bukan owner pin ini')),
      );
      setState(() => _isLoading = false);
      return;
    }

    String? newImageUrl = widget.pin.imageUrl;

    // Jika ganti gambar
    if (_newImage != null) {
      final fileBytes = await _newImage!.readAsBytes();
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${_newImage!.name}';

      await SupabaseService().client.storage.from('pins').uploadBinary(
        fileName,
        fileBytes,
        fileOptions: const FileOptions(upsert: false),  // Sekarang FileOptions terdeteksi
      );

      newImageUrl = SupabaseService().client.storage.from('pins').getPublicUrl(fileName);
    }

    // Update database
    await SupabaseService().client.from('pins').update({
      'title': _titleCtrl.text.trim(),
      'description': _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      if (newImageUrl != widget.pin.imageUrl) 'image_url': newImageUrl,
    }).eq('id', widget.pin.id);

    setState(() => _isLoading = false);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pin berhasil diupdate!')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Pin')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickNewImage,
              child: Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _newImageBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(_newImageBytes!, fit: BoxFit.cover),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(widget.pin.imageUrl, fit: BoxFit.cover),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(labelText: 'Title', border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descCtrl,
              decoration: InputDecoration(labelText: 'Description (opsional)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
              maxLines: 5,
              minLines: 3,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _updatePin,
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Update Pin', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}