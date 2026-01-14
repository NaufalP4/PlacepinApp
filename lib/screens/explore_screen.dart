import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:placepin_app/models/pin.dart';
import 'package:placepin_app/services/supabase_service.dart';  // Fix import
import 'package:placepin_app/screens/detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  List<Pin> searchResults = [];
  String query = '';
  bool isLoading = false;

  Future<void> _search() async {
    if (query.isEmpty) {
      searchResults = [];
      setState(() {});
      return;
    }

    setState(() => isLoading = true);
    final response = await SupabaseService().client  // Fix: .client
        .from('pins')
        .select()
        .or('title.ilike.%$query%,description.ilike.%$query%')
        .order('created_at', ascending: false);

    searchResults = response.map((map) => Pin.fromMap(map)).toList();
    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explore')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) => query = value,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                labelText: 'Search title or description',
                suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
              ),
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : searchResults.isEmpty && query.isNotEmpty
                    ? const Center(child: Text('No results found'))
                    : searchResults.isEmpty
                        ? const Center(child: Text('Type to search pins'))
                        : MasonryGridView.count(
                            crossAxisCount: 2,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            padding: const EdgeInsets.all(8),
                            itemCount: searchResults.length,
                            itemBuilder: (context, index) {
                              final pin = searchResults[index];
                              return GestureDetector(
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(pin: pin))),
                                child: Hero(
                                  tag: pin.id,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: CachedNetworkImage(imageUrl: pin.imageUrl, fit: BoxFit.cover),
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}