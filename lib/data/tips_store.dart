import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:lioby/firestore/firebase_service.dart';
import 'package:lioby/firestore/firestore_data_schema.dart';

class TipsStore extends ChangeNotifier {
  final List<TipData> _tips = [];
  StreamSubscription? _tipsSubscription;
  bool _isLoading = false;
  String? _selectedCategory;
  bool _attemptedLocalSeed = false;

  List<TipData> get tips => List.unmodifiable(_tips);
  bool get isLoading => _isLoading;
  String? get selectedCategory => _selectedCategory;

  List<String> get categories => ['alimentation', 'sommeil', 'santé', 'développement', 'activités'];

  @override
  void dispose() {
    _tipsSubscription?.cancel();
    super.dispose();
  }

  void clear() {
    _tipsSubscription?.cancel();
    _tips.clear();
    _isLoading = false;
    _attemptedLocalSeed = false;
    notifyListeners();
  }

  void initializeFirebaseListeners([String? category]) {
    _tipsSubscription?.cancel();
    _selectedCategory = category;
    _isLoading = true;
    _attemptedLocalSeed = false;
    notifyListeners();

    _tipsSubscription = FirebaseService.getTipsStream(category: category).listen((tipsList) async {
      if (tipsList.isEmpty && !_attemptedLocalSeed) {
        _attemptedLocalSeed = true;
        final seeds = _buildLocalSeedTips();
        _tips
          ..clear()
          ..addAll(category == null ? seeds : seeds.where((t) => t.category == category));
        _isLoading = false;
        notifyListeners();
        return;
      }

      _tips
        ..clear()
        ..addAll(tipsList);
      _isLoading = false;
      notifyListeners();
    }, onError: (Object error, StackTrace stack) {
      if (!_attemptedLocalSeed) {
        _attemptedLocalSeed = true;
        final seeds = _buildLocalSeedTips();
        _tips
          ..clear()
          ..addAll(category == null ? seeds : seeds.where((t) => t.category == category));
        _isLoading = false;
        notifyListeners();
      } else {
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  void filterByCategory(String? category) {
    if (_selectedCategory != category) {
      initializeFirebaseListeners(category);
    }
  }

  Future<void> addTip({
    required String title,
    required String content,
    required String category,
    List<String> tags = const [],
  }) async {
    final userId = FirebaseService.currentUserId;
    if (userId == null) return;

    final tip = TipData(
      id: FirebaseService.generateId(),
      title: title,
      content: content,
      category: category,
      authorId: userId,
      createdAt: DateTime.now(),
      tags: tags,
    );

    try {
      await FirebaseService.addTip(tip);
      // Local update will happen via stream listener
    } catch (e) {
      debugPrint('Error adding tip: $e');
      // Fallback to local storage
      _tips.insert(0, tip);
      notifyListeners();
    }
  }

  Future<void> likeTip(String tipId) async {
    try {
      await FirebaseService.likeTip(tipId);
      // Update local tip likes count optimistically
      final tipIndex = _tips.indexWhere((t) => t.id == tipId);
      if (tipIndex != -1) {
        final tip = _tips[tipIndex];
        final updatedTip = TipData(
          id: tip.id,
          title: tip.title,
          content: tip.content,
          category: tip.category,
          authorId: tip.authorId,
          createdAt: tip.createdAt,
          tags: tip.tags,
          likes: tip.likes + 1,
          isPublished: tip.isPublished,
        );
        _tips[tipIndex] = updatedTip;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error liking tip: $e');
    }
  }

  List<TipData> searchTips(String query) {
    if (query.isEmpty) return tips;
    final lowercaseQuery = query.toLowerCase();
    return _tips.where((tip) {
      return tip.title.toLowerCase().contains(lowercaseQuery) ||
             tip.content.toLowerCase().contains(lowercaseQuery) ||
             tip.tags.any((tag) => tag.toLowerCase().contains(lowercaseQuery));
    }).toList();
  }

  List<TipData> getTipsByCategory(String category) {
    return _tips.where((tip) => tip.category == category).toList();
  }

  List<TipData> getPopularTips({int limit = 10}) {
    final sortedTips = List<TipData>.from(_tips);
    sortedTips.sort((a, b) => b.likes.compareTo(a.likes));
    return sortedTips.take(limit).toList();
  }

  List<TipData> getRecentTips({int limit = 10}) {
    final sortedTips = List<TipData>.from(_tips);
    sortedTips.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sortedTips.take(limit).toList();
  }

  List<TipData> _buildLocalSeedTips() {
    final uid = FirebaseService.currentUserId ?? '_local_';
    final now = DateTime.now();
    return [
      // Alimentation
      TipData(
        id: FirebaseService.generateId(),
        title: 'Biberon: bonnes pratiques',
        content: """<p>Commencez par l'eau, ajoutez la poudre, mélangez sans secouer trop fort. Jetez les restes après 1 heure.</p>""",
        category: 'alimentation',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 2)),
        tags: ['biberon', 'hygiène', '0-6 mois'],
        likes: 2,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Diversification en douceur',
        content: '<p>Introduisez de nouvelles saveurs progressivement entre 4 et 6 mois selon avis médical. Textures lisses au début, 1 aliment à la fois.</p><ul><li>Surveillez les signes d\'allergie.</li><li>Pas de sel ni de sucre ajoutés.</li></ul>',
        category: 'alimentation',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 7)),
        tags: ['diversification', '4-6 mois'],
        likes: 1,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Allaitement: repères de faim',
        content: '<p>Regardez les signaux précoces: bouche qui cherche, mains à la bouche, agitation. N\'attendez pas les pleurs.</p><p>Variez les positions pour le confort.</p>',
        category: 'alimentation',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 9)),
        tags: ['allaitement', 'à la demande', '0-3 mois'],
        likes: 3,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Conservation des préparations',
        content: "<p>Préparez juste avant le repas. Au frigo (4°C), un biberon préparé peut se conserver jusqu'à 24 h si non commencé.</p><p>Ne réchauffez qu'une seule fois. Jamais de micro-ondes.</p>",
        category: 'alimentation',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 11)),
        tags: ['sécurité', 'biberon'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Batch cooking pour bébé',
        content: "<p>Préparez des purées en grande quantité et congelez en portions. Décongelez au frigo, réchauffez au bain-marie.</p>",
        category: 'alimentation',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 15)),
        tags: ['organisation', '6-12 mois'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Eau: quelle quantité ?',
        content: "<p>Entre 6 et 12 mois, proposez régulièrement quelques gorgées d'eau en complément du lait, surtout par forte chaleur.</p>",
        category: 'alimentation',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 16)),
        tags: ['hydratation', '6-12 mois'],
        likes: 0,
      ),

      // Sommeil
      TipData(
        id: FirebaseService.generateId(),
        title: 'Rituel du coucher',
        content: '<p>Bain tiède, histoire courte, lumière douce: répétez le même enchaînement chaque soir.</p>',
        category: 'sommeil',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 3)),
        tags: ['rituel', '0-12 mois'],
        likes: 4,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: "Fenêtres d'éveil par âge",
        content: '<p>Respectez des temps d\'éveil adaptés pour éviter le surmenage:</p><ul><li>0-3 mois: 45-90 min</li><li>3-6 mois: 1h15-2h</li><li>6-9 mois: 2-3h</li></ul>',
        category: 'sommeil',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 8)),
        tags: ['rythme', '0-9 mois'],
        likes: 2,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Siestes de qualité',
        content: '<p>Ambiance sombre, température 18-20°C, bruit blanc léger si besoin. Couchez au premier signe de fatigue.</p>',
        category: 'sommeil',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 10)),
        tags: ['sieste', 'environnement'],
        likes: 1,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: "Réveils nocturnes: c'est normal",
        content: '<p>Les cycles de sommeil des bébés sont courts. Rassurez sans sur-stimuler: voix douce, gestes lents, peu de lumière.</p>',
        category: 'sommeil',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 12)),
        tags: ['réveil', '0-12 mois'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Lumière du jour et rythmes',
        content: '<p>Exposez bébé à la lumière naturelle le matin pour aider son horloge biologique. Soir: lumière tamisée.</p>',
        category: 'sommeil',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 14)),
        tags: ['rythme', 'routine'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Transition des siestes',
        content: '<p>Vers 6-9 mois, passage de 3 à 2 siestes. Vers 12-18 mois, passage à 1 sieste. Adaptez selon les signes de fatigue.</p>',
        category: 'sommeil',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 18)),
        tags: ['sieste', '6-18 mois'],
        likes: 0,
      ),

      // Santé
      TipData(
        id: FirebaseService.generateId(),
        title: 'Température et hydratation',
        content: '<p>Chaleur ou fièvre: proposez plus souvent le sein/le biberon. Pièce à 18-20°C.</p>',
        category: 'santé',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 4)),
        tags: ['hydratation', 'confort'],
        likes: 1,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Lavage des mains',
        content: '<p>Lavez-vous les mains avant les repas, après le change et en rentrant de l\'extérieur. Réduit fortement les infections.</p>',
        category: 'santé',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 6)),
        tags: ['hygiène', 'prévention'],
        likes: 1,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Nez bouché: sérum physiologique',
        content: '<p>Instillez quelques gouttes de sérum physiologique et aspirez doucement avec un mouche-bébé si nécessaire, surtout avant les repas et le coucher.</p>',
        category: 'santé',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 9)),
        tags: ['rhume', 'soins'],
        likes: 2,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Fièvre: quand consulter?',
        content: '<p>Avant 3 mois: consultez rapidement. Au-delà: surveillez l\'état général, hydratez, et suivez l\'avis médical si la fièvre persiste >48h.</p>',
        category: 'santé',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 13)),
        tags: ['fièvre', 'urgence'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Trousse santé de base',
        content: '<p>Thermomètre, sérum physiologique, compresses stériles, crème pour le siège, paracétamol (sur avis), mouche-bébé.</p>',
        category: 'santé',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 17)),
        tags: ['prévention', 'trousse'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Prévenir l\'érythème fessier',
        content: '<p>Change fréquent, séchage minutieux, couche adaptée. Utilisez une crème barrière en prévention si rougeurs.</p>',
        category: 'santé',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 19)),
        tags: ['change', 'soins'],
        likes: 0,
      ),

      // Développement
      TipData(
        id: FirebaseService.generateId(),
        title: 'Tummy time guidé',
        content: '<p>Quelques minutes sur le ventre plusieurs fois par jour, toujours sous surveillance.</p>',
        category: 'développement',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 5)),
        tags: ['motricité', '0-6 mois'],
        likes: 3,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Parlez et décrivez',
        content: '<p>Décrivez vos gestes du quotidien, nommez les objets, répondez aux babillages: cela nourrit le langage.</p>',
        category: 'développement',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 6)),
        tags: ['langage', '0-12 mois'],
        likes: 1,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Motricité libre',
        content: '<p>Évitez les contenants prolongés (transat, cosy). Laissez bébé explorer au sol sur un tapis ferme et sécurisé.</p>',
        category: 'développement',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 8)),
        tags: ['motricité', 'sécurité'],
        likes: 2,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Jeux sensoriels simples',
        content: '<p>Contrastes visuels, textures douces, grelots sécurisés: de courtes sessions, souvent.</p>',
        category: 'développement',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 10)),
        tags: ['sensoriel', '0-6 mois'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Répondre aux pleurs',
        content: '<p>Répondre de manière sensible aux pleurs renforce l\'attachement et la sécurité affective.</p>',
        category: 'développement',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 15)),
        tags: ['attachement', '0-6 mois'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Cause à effet',
        content: '<p>Proposez des jouets qui réagissent (hochets, boîtes à musique). Aide à comprendre la relation cause-conséquence.</p>',
        category: 'développement',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 16)),
        tags: ['cognitif', '6-12 mois'],
        likes: 0,
      ),

      // Activités
      TipData(
        id: FirebaseService.generateId(),
        title: "Jeux d'éveil simples",
        content: "<p>Contrastes noir/blanc, voix et chansons: de courtes sessions, mais fréquentes.</p>",
        category: 'activités',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 6)),
        tags: ['éveil', '0-3 mois'],
        likes: 2,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Comptines et lectures',
        content: '<p>Chantez des comptines et lisez chaque jour, même quelques minutes. Favorise l\'attention et le lien.</p>',
        category: 'activités',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 7)),
        tags: ['lecture', 'lien'],
        likes: 1,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: "Tapis d'éveil bien aménagé",
        content: '<p>Espace dégagé, quelques jouets à portée, rotation régulière. Alternez sur le dos et le ventre selon l\'âge.</p>',
        category: 'activités',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 9)),
        tags: ['éveil', 'motricité'],
        likes: 1,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Sorties au grand air',
        content: '<p>Balades quotidiennes si possible: lumière naturelle, nouvelles odeurs et sons stimulent en douceur.</p>',
        category: 'activités',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 12)),
        tags: ['extérieur', 'routine'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Bac sensoriel sécurisé',
        content: '<p>Fécule de maïs + eau (oobleck), couscous fin, ou pâtes cuites. Toujours sous surveillance et sans petits objets.</p>',
        category: 'activités',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 13)),
        tags: ['sensoriel', '6-12 mois'],
        likes: 0,
      ),
      TipData(
        id: FirebaseService.generateId(),
        title: 'Yoga bébé tout doux',
        content: '<p>Étirements légers accompagnés de comptines. Respectez les limites de bébé, séances très courtes.</p>',
        category: 'activités',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 20)),
        tags: ['détente', '0-12 mois'],
        likes: 0,
      ),
    ];
  }
}