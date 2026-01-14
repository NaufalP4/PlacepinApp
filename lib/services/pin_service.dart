import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:placepin_app/models/pin.dart';
import 'package:placepin_app/services/supabase_service.dart';

class PinService {
  final client = SupabaseService().client;
  final bucket = 'pins';

  Future<List<Pin>> getAllPins() async {
    final response = await client
        .from('pins')
        .select()
        .order('created_at', ascending: false);

    return response.map((map) => Pin.fromMap(map)).toList();
  }

  Future<String?> uploadPin({
    required XFile imageFile,
    required String title,
    String? description,
  }) async {
    final session = client.auth.currentSession;

    if (session?.user == null) {  // PERBAIKAN: Gabungkan check null dengan aman
      return 'Session expired. Silakan logout & login ulang';
    }

    final userId = session!.user.id;  // Aman karena sudah dicek di atas

    try {
      final fileBytes = await imageFile.readAsBytes();
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${imageFile.name}';

      await client.storage.from(bucket).uploadBinary(
        fileName,
        fileBytes,
        fileOptions: const FileOptions(upsert: false),
      );

      final imageUrl = client.storage.from(bucket).getPublicUrl(fileName);

      await client.from('pins').insert({
        'user_id': userId,
        'title': title,
        'description': description,
        'image_url': imageUrl,
      });

      return null; // Sukses
    } on PostgrestException catch (e) {
      return 'Upload gagal (DB): ${e.message}';
    } on StorageException catch (e) {
      return 'Upload gambar gagal: ${e.message}';
    } catch (e) {
      return 'Error unknown: $e';
    }
  }
}