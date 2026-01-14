import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:placepin_app/models/pin.dart';
import 'package:placepin_app/services/interaction_service.dart';
import 'package:placepin_app/services/supabase_service.dart';

class DetailScreen extends StatefulWidget {
  final Pin pin;
  const DetailScreen({super.key, required this.pin});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  bool isLiked = false;
  int likeCount = 0;
  List<Map<String, dynamic>> comments = [];
  final _commentCtrl = TextEditingController();

  late StreamSubscription<List<Map<String, dynamic>>> realtimeComments;
  late StreamSubscription<List<Map<String, dynamic>>> realtimeLikes;

  @override
  void initState() {
    super.initState();
    _loadInitialData();

    realtimeComments = SupabaseService().client
        .from('comments')
        .stream(primaryKey: ['id'])
        .eq('pin_id', widget.pin.id)
        .order('created_at', ascending: true)
        .listen((data) {
          if (!mounted) return;
          setState(() {
            comments = data;
          });
        });

    realtimeLikes = SupabaseService().client
        .from('likes')
        .stream(primaryKey: ['id'])
        .eq('pin_id', widget.pin.id)
        .listen((_) {
          if (!mounted) return;
          _updateLikeStatus();
        });
  }

  Future<void> _loadInitialData() async {
    await _updateLikeStatus();
    comments = await InteractionService().getComments(widget.pin.id);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _updateLikeStatus() async {
    final liked = await InteractionService().isLiked(widget.pin.id);
    final count = await InteractionService().getLikeCount(widget.pin.id);

    if (!mounted) return;
    setState(() {
      isLiked = liked;
      likeCount = count;
    });
  }

  Future<void> _addReply(String? parentId) async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;

    _commentCtrl.clear();

    await InteractionService()
        .addComment(widget.pin.id, text, parentId: parentId);

    // 🔥 Optimistic UI
    setState(() {});
  }

  @override
  void dispose() {
    realtimeComments.cancel();
    realtimeLikes.cancel();
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = SupabaseService().currentUserId;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glowColor = isDark ? Colors.pink : Colors.pinkAccent;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 400,
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: widget.pin.id,
                child: CachedNetworkImage(
                  imageUrl: widget.pin.imageUrl,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.pin.title,
                      style: GoogleFonts.poppins(
                          fontSize: 24, fontWeight: FontWeight.bold)),
                  if (widget.pin.description != null) ...[
                    const SizedBox(height: 8),
                    Text(widget.pin.description!,
                        style: const TextStyle(fontSize: 16)),
                  ],
                  const SizedBox(height: 16),

                  /// ❤️ LIKE
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () async {
                          await InteractionService()
                              .toggleLike(widget.pin.id);

                          // 🔥 langsung update UI
                          setState(() {
                            isLiked = !isLiked;
                            likeCount += isLiked ? 1 : -1;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color:
                                isLiked ? Colors.pink : Colors.grey[300],
                            boxShadow: isLiked
                                ? [
                                    BoxShadow(
                                      color:
                                          glowColor.withAlpha(153),
                                      blurRadius: 20,
                                      spreadRadius: 5,
                                    )
                                  ]
                                : [],
                          ),
                          child: Icon(
                            isLiked
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color:
                                isLiked ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('$likeCount likes',
                          style: const TextStyle(fontSize: 16)),
                    ],
                  ),

                  const Divider(height: 32),
                  Text('Comments',
                      style: GoogleFonts.poppins(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),

                  /// 💬 COMMENTS
                  ListView.builder(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    itemCount: comments.length,
                    itemBuilder: (ctx, i) {
                      final comment = comments[i];
                      final profiles =
                          comment['profiles']
                              as Map<String, dynamic>?;
                      final displayName =
                          profiles?['full_name'] ??
                              profiles?['username'] ??
                              'User';

                      final isOwner =
                          currentUserId == comment['user_id'];
                      final isReply =
                          comment['parent_id'] != null;

                      return Padding(
                        padding:
                            EdgeInsets.only(left: isReply ? 40 : 0),
                        child: Card(
                          child: ListTile(
                            title: Text(displayName),
                            subtitle: Text(comment['text']),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                /// REPLY
                                TextButton(
                                  onPressed: () {
                                    _commentCtrl.clear();
                                    showDialog(
                                      context: context,
                                      builder: (ctx) =>
                                          AlertDialog(
                                        title: const Text(
                                            'Reply Comment'),
                                        content: TextField(
                                          controller:
                                              _commentCtrl,
                                          maxLines: 3,
                                          decoration:
                                              const InputDecoration(
                                                  hintText:
                                                      'Tulis reply...'),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(
                                                        ctx)
                                                    .pop(),
                                            child: const Text(
                                                'Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () async {
                                              await _addReply(
                                                  comment['id']);
                                              Navigator.of(
                                                      ctx)
                                                  .pop();
                                            },
                                            child:
                                                const Text('Send'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  child: const Text('Reply',
                                      style: TextStyle(
                                          color: Colors.blue)),
                                ),

                                /// MENU
                                PopupMenuButton<String>(
                                  onSelected:
                                      (value) async {
                                    if (value ==
                                        'delete') {
                                      await InteractionService()
                                          .deleteComment(
                                              comment['id']);

                                      // 🔥 langsung hilang
                                      setState(() {
                                        comments.removeWhere(
                                            (c) =>
                                                c['id'] ==
                                                comment['id']);
                                      });
                                    } else if (value ==
                                            'edit' &&
                                        isOwner) {
                                      final controller =
                                          TextEditingController(
                                              text: comment[
                                                  'text']);
                                      final result =
                                          await showDialog<
                                              String>(
                                        context: context,
                                        builder: (ctx) =>
                                            AlertDialog(
                                          title: const Text(
                                              'Edit Comment'),
                                          content: TextField(
                                              controller:
                                                  controller,
                                              maxLines: 3),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(
                                                          ctx)
                                                      .pop(),
                                              child: const Text(
                                                  'Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(
                                                          ctx)
                                                      .pop(controller
                                                          .text
                                                          .trim()),
                                              child:
                                                  const Text('Save'),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (result != null &&
                                          result.isNotEmpty) {
                                        await InteractionService()
                                            .editComment(
                                                comment['id'],
                                                result);

                                        // 🔥 update teks langsung
                                        setState(() {
                                          comment['text'] =
                                              result;
                                        });
                                      }
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    if (isOwner)
                                      const PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit')),
                                    const PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete',
                                            style: TextStyle(
                                                color:
                                                    Colors.red))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  /// ADD COMMENT
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentCtrl,
                          decoration: InputDecoration(
                            labelText: 'Add comment',
                            border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(24)),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send),
                        onPressed: () async {
                          if (_commentCtrl.text.isNotEmpty) {
                            await _addReply(null);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
