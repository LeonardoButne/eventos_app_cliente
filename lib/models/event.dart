import 'package:cloud_firestore/cloud_firestore.dart';

class PriceOption {
  final String type;
  final double price;
  final int availableQuantity;

  PriceOption({
    required this.type,
    required this.price,
    required this.availableQuantity,
  });

  factory PriceOption.fromMap(Map<String, dynamic> map) {
    return PriceOption(
      type: map['type'] as String,
      price: (map['price'] as num).toDouble(),
      availableQuantity: (map['availableQuantity'] as num).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'price': price,
      'availableQuantity': availableQuantity,
    };
  }
}

class Event {
  final String id;
  final String name;
  final String description;
  final DateTime date; // Data e hora de início do evento
  final DateTime? endDate; // Data e hora de término do evento
  final String location;
  final String address;
  final String imageUrl;
  final String? videoUrl;
  final String eventType;
  final List<PriceOption> priceOptions;

  Event({
    required this.id,
    required this.name,
    required this.description,
    required this.date,
    this.endDate,
    required this.location,
    required this.address,
    required this.imageUrl,
    this.videoUrl,
    required this.eventType,
    required this.priceOptions,
  });

  /// Retorna true se o evento está em andamento no momento atual
  bool get isOngoing {
    final now = DateTime.now();
    final eventEnd = endDate ?? date.add(const Duration(hours: 4)); // Fallback de 4 horas se não houver endDate

    return now.isAfter(date) && now.isBefore(eventEnd);
  }

  /// Retorna a duração do evento em horas
  Duration get duration {
    if (endDate != null) {
      return endDate!.difference(date);
    }
    return const Duration(hours: 4); // Duração padrão se não houver endDate
  }

  /// Retorna true se o evento é próximo (nos próximos 30 dias)
  bool get isUpcoming {
    final now = DateTime.now();
    final thirtyDaysFromNow = now.add(const Duration(days: 30));

    return date.isAfter(now) && date.isBefore(thirtyDaysFromNow);
  }

  factory Event.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    print('Dados do Firestore para ${data['name']}: $data');
    print('Tipo de data[\'priceOptions\']: ${data['priceOptions']?.runtimeType}');

    List<PriceOption> loadedPriceOptions = [];
    if (data['priceOptions'] is List) {
      loadedPriceOptions = (data['priceOptions'] as List)
          .map((item) {
        if (item is Map<String, dynamic>) {
          return PriceOption.fromMap(item);
        }
        return null;
      })
          .whereType<PriceOption>()
          .toList();
    } else {
      print('AVISO: priceOptions não é uma lista ou está ausente. Tipo: ${data['priceOptions']?.runtimeType}');
    }

    // Conversão da data de término
    DateTime? eventEndDate;
    if (data['endDate'] != null) {
      try {
        eventEndDate = (data['endDate'] as Timestamp).toDate();
      } catch (e) {
        print('AVISO: Erro ao converter endDate: $e');
        // Se houver erro na conversão, endDate ficará null
      }
    }

    return Event(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      endDate: eventEndDate,
      location: data['location'] ?? '',
      address: data['address'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      videoUrl: data['videoUrl'],
      eventType: data['eventType'] ?? '',
      priceOptions: loadedPriceOptions,
    );
  }

  /// Converte o Event para Map para salvar no Firestore
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'date': Timestamp.fromDate(date),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'location': location,
      'address': address,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl,
      'eventType': eventType,
      'priceOptions': priceOptions.map((option) => option.toMap()).toList(),
    };
  }
}