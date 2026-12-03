import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const PokemonApp());
}

class PokemonApp extends StatelessWidget {
  const PokemonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pokémon API',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
        ),
        useMaterial3: true,
      ),
      home: const PokemonList(),
    );
  }
}

class PokemonItem {
  const PokemonItem({
    required this.id,
    required this.name,
    required this.imageUrl,
  });

  final int id;
  final String name;
  final String? imageUrl;
}

class PokemonList extends StatefulWidget {
  const PokemonList({super.key});

  @override
  State<PokemonList> createState() => _PokemonListState();
}

class _PokemonListState extends State<PokemonList> {
  static const int _pageSize = 20;

  late final _pagingController = PagingController<int, PokemonItem>(
    getNextPageKey: (state) =>
        state.lastPageIsEmpty ? null : state.nextIntPageKey,
    fetchPage: _fetchPokemonPage,
  );

  Future<List<PokemonItem>> _fetchPokemonPage(int pageKey) async {
    final offset = (pageKey - 1) * _pageSize;
    final url = Uri.parse(
      'https://pokeapi.co/api/v2/pokemon?limit=$_pageSize&offset=$offset',
    );

    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception(
        'Error al cargar los Pokémon (código ${response.statusCode}).',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final results =
        (data['results'] as List<dynamic>).cast<Map<String, dynamic>>();

    if (results.isEmpty) {
      return const [];
    }

    return Future.wait(
      results.asMap().entries.map((entry) async {
        final pokemon = entry.value;
        final fallbackId = offset + entry.key + 1;
        final detailsResponse = await http.get(
          Uri.parse(pokemon['url'] as String),
        );

        if (detailsResponse.statusCode == 200) {
          final detailsData =
              jsonDecode(detailsResponse.body) as Map<String, dynamic>;
          final sprites = detailsData['sprites'] as Map<String, dynamic>?;

          return PokemonItem(
            id: (detailsData['id'] as int?) ?? fallbackId,
            name: pokemon['name'] as String,
            imageUrl: sprites?['front_default'] as String?,
          );
        }

        return PokemonItem(
          id: fallbackId,
          name: pokemon['name'] as String,
          imageUrl: null,
        );
      }),
    );
  }

  @override
  void dispose() {
    _pagingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Pokémon'),
        actions: [
          IconButton(
            onPressed: _pagingController.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _pagingController.refresh(),
        child: PagingListener<int, PokemonItem>(
          controller: _pagingController,
          builder: (context, state, fetchNextPage) =>
              PagedListView<int, PokemonItem>(
            state: state,
            fetchNextPage: fetchNextPage,
            builderDelegate: PagedChildBuilderDelegate<PokemonItem>(
              itemBuilder: (context, pokemon, index) => ListTile(
                leading: pokemon.imageUrl != null
                    ? Image.network(
                        pokemon.imageUrl!,
                        width: 60,
                        height: 60,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(Icons.image_not_supported);
                        },
                      )
                    : const Icon(Icons.image_not_supported),
                title: Text(pokemon.name.toUpperCase()),
                subtitle: Text('Pokémon #${pokemon.id}'),
              ),
              firstPageErrorIndicatorBuilder: (context) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Error al cargar los Pokémon: ${state.error}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _pagingController.refresh,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              ),
              newPageErrorIndicatorBuilder: (context) => Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('Error al cargar más Pokémon.'),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: fetchNextPage,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
              noItemsFoundIndicatorBuilder: (context) => const Center(
                child: Text('No se encontraron Pokémon.'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
