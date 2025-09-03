import 'package:flutter/material.dart';
import 'package:eventos_app_cliente/services/event_service.dart';
import 'package:eventos_app_cliente/models/event.dart';
import 'package:intl/intl.dart';
import 'package:eventos_app_cliente/screens/event_details/event_details_screen.dart';
import '../category/all_categories_screen.dart';
import '../category/category_events_screen.dart';
import '../user_tickets/user_tickets_screen.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'dart:async';

Timer? _debounceTimer;
Timer? _refreshTimer;
Map<String, int> _categoryCounts = {};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final EventService _eventService = EventService();
  String? _selectedCategoryFilter;
  final TextEditingController _searchController = TextEditingController();

  final List<String> _eventCategories = [
    'Música',
    'Teatro',
    'Dança',
    'Exposições',
    'Cinema',
    'Esporte',
    'Literatura',
    'Comédia',
  ];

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
    _debounceTimer?.cancel();
    _refreshTimer?.cancel(); // Cancela o timer de atualização automática
    super.dispose();
  }
  // Método para calcular o tempo restante até o evento terminar
  String _getTimeUntilEnd(Event event) {
    final now = DateTime.now();
    final eventEnd = event.endDate ?? event.date.add(const Duration(hours: 4));

    if (now.isAfter(eventEnd)) {
      return "Evento finalizado";
    }

    final difference = eventEnd.difference(now);

    if (difference.inDays > 0) {
      return "Termina em ${difference.inDays} ${difference.inDays == 1 ? 'dia' : 'dias'}";
    } else if (difference.inHours > 0) {
      final minutes = difference.inMinutes % 60;
      if (minutes > 0) {
        return "Termina em ${difference.inHours}h ${minutes}min";
      } else {
        return "Termina em ${difference.inHours} ${difference.inHours == 1 ? 'hora' : 'horas'}";
      }
    } else if (difference.inMinutes > 0) {
      return "Termina em ${difference.inMinutes} ${difference.inMinutes == 1 ? 'minuto' : 'minutos'}";
    } else {
      return "Terminando agora";
    }
  }

// Método para obter a cor do alerta baseado no tempo restante
  Color _getTimeAlertColor(Event event) {
    final now = DateTime.now();
    final eventEnd = event.endDate ?? event.date.add(const Duration(hours: 4));
    final difference = eventEnd.difference(now);

    if (difference.inMinutes <= 30) {
      return Colors.red; // Vermelho para menos de 30 minutos
    } else if (difference.inHours <= 2) {
      return Colors.orange; // Laranja para menos de 2 horas
    } else {
      return Colors.green; // Verde para mais de 2 horas
    }
  }

  // Método para inicializar o timer de atualização automática
  @override
  void initState() {
    super.initState();
    // // Atualiza a tela a cada minuto para manter os eventos em andamento atualizados
    // _refreshTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
    //   if (mounted) {
    //     setState(() {}); // Força a reconstrução dos StreamBuilders
    //   }
    // });
  }

  Stream<List<Event>> _getFilteredEvents({bool? isNearest, bool? isOnGoing}) {
    return _eventService.searchEvents(
      eventType: _selectedCategoryFilter,
      query: _searchController.text.isEmpty ? null : _searchController.text,
    ).map((events) {
      if (isNearest == true) {
        // Usar o método isUpcoming do model
        return events.where((event) => event.isUpcoming).toList();
      }

      if (isOnGoing == true) {
        // Usar o método isOngoing do model
        return events.where((event) => event.isOngoing).toList();
      }

      return events;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                _buildSectionHeader('Eventos próximos', 'Ver todos'),
                const SizedBox(height: 15),
                _buildNearestEventsSection(),
                const SizedBox(height: 30),
                _buildSectionHeader('Categorias', 'Ver todas'),
                const SizedBox(height: 15),
                _buildCategoriesSection(),
                const SizedBox(height: 30),
                _buildSectionHeader('Em Andamento', 'Ver todos'),
                const SizedBox(height: 15),
                _buildOnGoingEventsSection(),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 280,
      floating: false,
      pinned: false,
      backgroundColor: const Color(0xFF1a1a2e),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(),
                  const SizedBox(height: 10),
                  _buildTitle(),
                  const SizedBox(height: 10),
                  _buildSearchBar(),
                  const SizedBox(height: 20),
                  _buildCategoryChips(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildLogo(),
        _buildTopIcons(),
      ],
    );
  }

  Widget _buildLogo() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.event,
            color: Color(0xFF1a1a2e),
            size: 20,
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'OndeÉQueTá.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTopIcons() {
    return Row(
      children: [
        _buildTopIconButton(
          Icons.notifications_none,
              () => _showSnackBar('Notificações em breve!'),
        ),
        const SizedBox(width: 8),
        _buildTopIconButton(
          Icons.person,
              () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const UserTicketsScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildTopIconButton(IconData icon, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildTitle() {
    return const Text(
      'Encontre eventos incríveis\nperto de você.',
      style: TextStyle(
        color: Colors.white,
        fontSize: 24,
        fontWeight: FontWeight.bold,
        height: 1.2,
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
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
          hintText: 'Pesquisar eventos...',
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
          // Cancela o timer anterior se existir
          if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

          // Cria um novo timer para aguardar 500ms antes de fazer a pesquisa
          _debounceTimer = Timer(const Duration(milliseconds: 500), () {
            setState(() {}); // Força a reconstrução dos StreamBuilders
          });
        },
      ),
    );
  }

  Widget _buildCategoryChips() {
    // Adiciona "Todos" no início da lista
    final allCategories = ['Todos', ..._eventCategories];

    return SizedBox(
      height: 35,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: allCategories.length,
        itemBuilder: (context, index) {
          final category = allCategories[index];
          final isSelected = (category == 'Todos' && _selectedCategoryFilter == null) ||
              _selectedCategoryFilter == category;

          return Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  // Se clicar em "Todos", limpa o filtro
                  if (category == 'Todos') {
                    _selectedCategoryFilter = null;
                  } else {
                    _selectedCategoryFilter = category;
                  }
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? Colors.transparent : Colors.white.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  category,
                  style: TextStyle(
                    color: isSelected ? const Color(0xFF1a1a2e) : Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

// 2. Atualizar o método _buildSectionHeader() no home_screen.dart:
  Widget _buildSectionHeader(String title, String actionText) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          TextButton(
            onPressed: () {
              // Verificar se é a seção de categorias
              if (title == 'Categorias') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AllCategoriesScreen(),
                  ),
                );
              } else {
                // Para outras seções, mostrar snackbar
                _showSnackBar('$actionText em breve!');
              }
            },
            child: Text(
              actionText,
              style: const TextStyle(
                color: Colors.pink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNearestEventsSection() {
    return SizedBox(
      height: 280,
      child: StreamBuilder<List<Event>>(
        stream: _getFilteredEvents(isNearest: true),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Nenhum evento próximo.'));
          }

          return ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) => _buildEventCard(snapshot.data![index]),
          );
        },
      ),
    );
  }

  Widget _buildEventCard(Event event) {
    return GestureDetector(
      onTap: () => _navigateToEventDetails(event),
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 0,
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildEventImage(event),
            _buildEventDetails(event),
          ],
        ),
      ),
    );
  }

  Widget _buildEventImage(Event event) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: Image.network(
            event.imageUrl,
            height: 140,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              height: 140,
              color: Colors.grey[200],
              child: const Icon(Icons.broken_image, size: 50),
            ),
          ),
        ),
        _buildEventTypeChip(event.eventType),
        _buildFavoriteButton(),
      ],
    );
  }

  Widget _buildEventTypeChip(String eventType) {
    return Positioned(
      top: 10,
      left: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          eventType,
          style: const TextStyle(fontSize: 12, color: Colors.black),
        ),
      ),
    );
  }

  Widget _buildFavoriteButton() {
    return Positioned(
      top: 10,
      right: 10,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.favorite_border,
          color: Colors.red,
          size: 16,
        ),
      ),
    );
  }

  Widget _buildEventDetails(Event event) {
    return Padding(
      padding: const EdgeInsets.all(15.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            event.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          _buildOrganizerInfo(),
          Divider(color: Colors.grey[300]),
          _buildPriceAndParticipants(event),
          const SizedBox(height: 4),
          Text(
            DateFormat('dd MMM, yyyy').format(event.date),
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrganizerInfo() {
    return Row(
      children: [
        const CircleAvatar(
          radius: 10,
          backgroundImage: NetworkImage('https://via.placeholder.com/20'),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Event Organizer',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildPriceAndParticipants(Event event) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          NumberFormat.currency(
            locale: 'pt_MZ',
            symbol: 'MZN',
            decimalDigits: 0,
          ).format(
            event.priceOptions.isNotEmpty ? event.priceOptions.first.price : 0,
          ),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.pink,
          ),
        ),
        FutureBuilder<int>(
          future: _eventService.getParticipantsCountForEvent(event.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(strokeWidth: 1),
              );
            }
            if (snapshot.hasError) {
              return const Text('Erro', style: TextStyle(fontSize: 10, color: Colors.red));
            }
            final count = snapshot.data ?? 0;
            return Text(
              '$count ${count == 1 ? 'Participante' : 'Participantes'}',
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[600],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCategoriesSection() {
    return FutureBuilder<Map<String, int>>(
      future: _getCategoriesWithCounts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text('Erro ao carregar categorias: ${snapshot.error}'),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text('Nenhuma categoria disponível.'),
            ),
          );
        }

        final categories = snapshot.data!;
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final category = categories.keys.elementAt(index);
            final count = categories[category]!;
            return _buildCategoryItem(category, count);
          },
        );
      },
    );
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

// 4. Atualizar o método _buildCategoryItem() para aceitar int em vez de String:
  Widget _buildCategoryItem(String category, int eventCount) {
    final IconData categoryIcon = _categoryIcons[category] ?? FontAwesomeIcons.calendar;

    return GestureDetector(
      onTap: () {
        // Navegar para a tela de eventos da categoria
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CategoryEventsScreen(
              category: category,
              categoryIcon: categoryIcon,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                categoryIcon,
                color: Colors.grey[700],
                size: 20,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '$eventCount ${eventCount == 1 ? 'Evento' : 'Eventos'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
// StreamBuilder atualizado para eventos em andamento
  Widget _buildOnGoingEventsSection() {
    return StreamBuilder<List<Event>>(
      stream: _getFilteredEvents(isOnGoing: true),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Erro: ${snapshot.error}'));
        }

        // Filtrar eventos que ainda estão em andamento no momento da renderização
        final ongoingEvents = snapshot.data?.where((event) => event.isOngoing).toList() ?? [];

        if (ongoingEvents.isEmpty) {
          return _buildNoOngoingEventsMessage();
        }

        return _buildOngoingEventsList(ongoingEvents);
      },
    );
  }

  Widget _buildNoOngoingEventsMessage() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 40.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.event_busy,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Nenhum evento em andamento',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Não há eventos acontecendo no momento.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  Widget _buildOngoingEventsList(List<Event> events) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      itemCount: events.length,
      itemBuilder: (context, index) => _buildOngoingEventCard(events[index]),
    );
  }

  // Card atualizado para eventos em andamento
  Widget _buildOngoingEventCard(Event event) {
    return GestureDetector(
      onTap: () => _navigateToEventDetails(event),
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
        child: Stack(
          children: [
            Row(
              children: [
                _buildEventThumbnail(event.imageUrl),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildEventHeader(
                          event.eventType,
                          NumberFormat.currency(
                            locale: 'pt_MZ',
                            symbol: 'MZN',
                            decimalDigits: 0,
                          ).format(
                            event.priceOptions.isNotEmpty ? event.priceOptions.first.price : 0,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          event.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        FutureBuilder<int>(
                          future: _eventService.getParticipantsCountForEvent(event.id),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 1),
                              );
                            }
                            if (snapshot.hasError) {
                              return Text(
                                'Erro • ${DateFormat('dd MMM, yyyy').format(event.date)}',
                                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                              );
                            }
                            final count = snapshot.data ?? 0;
                            return Text(
                              '$count ${count == 1 ? 'Participante' : 'Participantes'} • ${DateFormat('dd MMM, yyyy').format(event.date)}',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // Alerta de tempo restante
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getTimeAlertColor(event),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.access_time,
                      color: Colors.white,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _getTimeUntilEnd(event),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventThumbnail(String imageUrl) {
    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(left: Radius.circular(15)),
      child: Image.network(
        imageUrl,
        width: 80,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: 80,
          height: 80,
          color: Colors.grey[200],
          child: const Icon(Icons.broken_image, size: 40),
        ),
      ),
    );
  }

  Widget _buildEventHeader(String type, String price) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            type,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ),
        const Spacer(),
        Text(
          price,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: price == 'Free' ? Colors.green : Colors.pink,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 0,
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNavItem(Icons.home, 'Home', true, () {}),
              _buildNavItem(Icons.favorite_border, 'Favorite', false, () {}),
              _buildCenterButton(),
              _buildNavItem(Icons.confirmation_number_outlined, 'Bilhetes', false, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const UserTicketsScreen()),
                );
              }),
              _buildNavItem(Icons.person_outline, 'Profile', false, () {}),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterButton() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: Colors.pink,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.add,
        color: Colors.white,
        size: 24,
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? Colors.pink : Colors.grey,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isSelected ? Colors.pink : Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToEventDetails(Event event) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EventDetailsScreen(event: event),
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}