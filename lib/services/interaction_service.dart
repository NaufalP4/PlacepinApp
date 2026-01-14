import 'package:placepin_app/services/supabase_service.dart';

class InteractionService {
  final client = SupabaseService().client;

  // Like toggle
  Future<void> toggleLike(String pinId) async {
    final userId = SupabaseService().currentUserId;
    if (userId == null) return;

    final existing = await client
        .from('likes')
        .select()
        .eq('pin_id', pinId)
        .eq('user_id', userId)
        .maybeSingle();

    if (existing != null) {
      await client.from('likes').delete().eq('pin_id', pinId).eq('user_id', userId);
    } else {
      await client.from('likes').insert({'pin_id': pinId, 'user_id': userId});
    }
  }

  Future<bool> isLiked(String pinId) async {
    final userId = SupabaseService().currentUserId;
    if (userId == null) return false;

    final existing = await client
        .from('likes')
        .select()
        .eq('pin_id', pinId)
        .eq('user_id', userId)
        .maybeSingle();

    return existing != null;
  }

  Future<int> getLikeCount(String pinId) async {
    final response = await client
        .from('likes')
        .select()
        .eq('pin_id', pinId);

    return response.length;
  }

  // Add comment (support reply dengan parentId)
  Future<void> addComment(String pinId, String text, {String? parentId}) async {
    final userId = SupabaseService().currentUserId;
    if (userId == null) return;

    await client.from('comments').insert({
      'pin_id': pinId,
      'user_id': userId,
      'text': text,
      if (parentId != null) 'parent_id': parentId,
    });
  }

  // Tambah method edit comment
  Future<void> editComment(String commentId, String newText) async {
    final userId = SupabaseService().currentUserId;
    if (userId == null) return;

    await client.from('comments').update({'text': newText.trim()}).eq('id', commentId).eq('user_id', userId);
  }

  Future<List<Map<String, dynamic>>> getComments(String pinId) async {
    final response = await client
        .from('comments')
        .select('*, profiles(username, full_name)')
        .eq('pin_id', pinId)
        .order('created_at', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  }

  // Delete comment (RLS handle owner, pin owner bisa delete any via policy)
  Future<void> deleteComment(String commentId) async {
    await client.from('comments').delete().eq('id', commentId);
  }
}