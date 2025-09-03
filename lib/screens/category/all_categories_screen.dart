import 'package:flutter/material.dart';
import 'package:eventos_app_cliente/services/event_service.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'category_events_screen.dart';

class AllCategoriesScreen extends StatefulWidget {
  const AllCategoriesScreen({super.key});

  @override
  State<AllCategoriesScreen> createState() => _AllCategoriesScreenState();
}

class _AllCategoriesScreenState extends State<AllCategoriesScreen> {
  final EventService _eventService = EventService();
  final TextEditingController _searchController = TextEditingController();

  final Map<String, IconData> _categoryIcons = {
    'Música': FontAwesomeIcons.music,
    'Teatro': FontAwesomeIcons.mask,
    'Dança': FontAwesomeIcons.person,
    'Exposições': FontAwesomeIcons.lightbulb,
    'Cinema': FontAwesomeIcons.film,
    'Esporte': FontAwesomeIcons.volleyball,
    'Literatura': FontAwesomeIcons.bookOpen,
    'Comédia': FontAwesomeIcons.faceLaughBeam,
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<Map<String, int>> _getCategoriesWithCounts() async {
    try {
      final events = await _eventService.searchEvents().first;
      final Map<String, int> categoryCounts = {};

      for (final event in events) {
        final category = event.eventType;
        categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
      }

      return categoryCounts;
    } catch (e) {
      throw Exception('Erro ao buscar categorias: $e');
    }
  }

  Map<String, int> _filterCategories(Map<String, int> categories) {
    if (_searchController.text.isEmpty) return categories;

    final searchTerm = _searchController.text.toLowerCase();
    return Map.fromEntries(
      categories.entries.where((entry) =>
          entry.key.toLowerCase().contains(searchTerm)
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildSearchSection(),
          _buildStatsSection(),
          Expanded(
            child: _buildCategoriesList(),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF1a1a2e),
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Todas as Categorias',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.sort, color: Colors.white),
          onPressed: () {
            _showSortOptions();
          },
        ),
      ],
    );
  }

  Widget _buildSearchSection() {
    return Container(
      color: const Color(0xFF1a1a2e),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Pesquisar categorias...',
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
              icon: const Icon(Icons.clear, color: Colors.grey),
              onPressed: () {
                setState(() {
                  _searchController.clear();
                });
              },
            )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          ),
          onChanged: (value) {
            setState(() {});
          },
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    return FutureBuilder<Map<String, int>>(
      future: _getCategoriesWithCounts(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final categories = _filterCategories(snapshot.data!);
        final totalCategories = categories.length;
        final totalEvents = categories.values.fold(0, (sum, count) => sum + count);

        return Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              _buildStatItem('Categorias', totalCategories.toString(), Icons.category),
              const SizedBox(width: 30),
              _buildStatItem('Total de Eventos', totalEvents.toString(), Icons.event),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Expanded(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesList() {
    return FutureBuilder<Map<String, int>>(
      future: _getCategoriesWithCounts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _buildErrorState(snapshot.error.toString());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyState();
        }

        final allCategories = snapshot.data!;
        final filteredCategories = _filterCategories(allCategories);

        if (filteredCategories.isEmpty) {
          return _buildNoResultsState();
        }

        // Ordenar por número de eventos (decrescente)
        final sortedEntries = filteredCategories.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: sortedEntries.length,
          itemBuilder: (context, index) {
            final entry = sortedEntries[index];
            return _buildCategoryCard(entry.key, entry.value, index);
          },
        );
      },
    );
  }

  Widget _buildCategoryCard(String category, int eventCount, int index) {
    final IconData categoryIcon = _categoryIcons[category] ?? FontAwesomeIcons.calendar;

    return GestureDetector(
      onTap: () => _navigateToCategoryEvents(category, categoryIcon),
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 0,
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              // Ranking
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _getRankingColor(index),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '#${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 15),

              // Ícone da categoria
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  categoryIcon,
                  color: Colors.grey[700],
                  size: 24,
                ),
              ),
              const SizedBox(width: 15),

              // Informações da categoria
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$eventCount ${eventCount == 1 ? 'evento disponível' : 'eventos disponíveis'}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),

              // Seta e badge de contagem
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.pink.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      eventCount.toString(),
                      style: const TextStyle(
                        color: Colors.pink,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.grey,
                    size: 16,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getRankingColor(int index) {
    switch (index) {
      case 0: return Colors.amber; // Ouro
      case 1: return Colors.grey; // Prata
      case 2: return Colors.brown; // Bronze
      default: return Colors.pink;
    }
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text('Erro ao carregar categorias'),
          const SizedBox(height: 8),
          Text(error, style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => setState(() {}),
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.category_outlined, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('Nenhuma categoria encontrada'),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('Nenhuma categoria encontrada'),
          const SizedBox(height: 8),
          Text('Tenta pesquisar por outro termo'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _searchController.clear();
              });
            },
            child: const Text('Limpar pesquisa'),
          ),
        ],
      ),
    );
  }

  void _navigateToCategoryEvents(String category, IconData categoryIcon) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CategoryEventsScreen(
          category: category,
          categoryIcon: categoryIcon,
        ),
      ),
    );
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Ordenar por',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.trending_down),
              title: const Text('Mais eventos'),
              onTap: () {
                Navigator.pop(context);
                // Já está ordenado por padrão
              },
            ),
            ListTile(
              leading: const Icon(Icons.trending_up),
              title: const Text('Menos eventos'),
              onTap: () {
                Navigator.pop(context);
                // Implementar ordenação crescente
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ordenação em desenvolvimento!')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.sort_by_alpha),
              title: const Text('Ordem alfabética'),
              onTap: () {
                Navigator.pop(context);
                // Implementar ordenação alfabética
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ordenação em desenvolvimento!')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}