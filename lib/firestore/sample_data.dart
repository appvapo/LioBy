import 'package:lioby/firestore/firebase_service.dart';
import 'package:lioby/firestore/firestore_data_schema.dart';

class SampleDataSeeder {
  static Future<void> seedSampleData(String childId) async {
    final userId = FirebaseService.currentUserId;
    if (userId == null) return;
    if (childId.isEmpty) return;

    try {
      await _addSampleSuiviEvents(childId);
      await _addSampleTreatments(childId);
      await _addSampleAppointments(childId);
      await _addSampleTips();
    } catch (e) {
      print('Error seeding sample data: $e');
    }
  }

  static Future<void> _addSampleSuiviEvents(String childId) async {
    final now = DateTime.now();
    
    // Sample couche events
    for (int i = 0; i < 5; i++) {
      final event = SuiviEventData(
        id: FirebaseService.generateId(),
        type: 'couche',
        time: now.subtract(Duration(hours: i * 2)),
        coucheKind: ['Pipi', 'Caca', 'Mixte'][i % 3],
        createdAt: now.subtract(Duration(hours: i * 2)),
      );
      await FirebaseService.addSuiviEvent(event, childId: childId);
    }

    // Sample biberon events
    for (int i = 0; i < 8; i++) {
      final event = SuiviEventData(
        id: FirebaseService.generateId(),
        type: 'biberon',
        time: now.subtract(Duration(hours: i * 3)),
        ml: 120 + (i * 20),
        createdAt: now.subtract(Duration(hours: i * 3)),
      );
      await FirebaseService.addSuiviEvent(event, childId: childId);
    }

    // Sample sleep events
    for (int i = 0; i < 6; i++) {
      final event = SuiviEventData(
        id: FirebaseService.generateId(),
        type: 'lit',
        time: now.subtract(Duration(hours: i * 4)),
        sleepDurationMinutes: 60 + (i * 30),
        createdAt: now.subtract(Duration(hours: i * 4)),
      );
      await FirebaseService.addSuiviEvent(event, childId: childId);
    }
  }

  static Future<void> _addSampleTreatments(String childId) async {
    final sampleTreatments = [
      {
        'name': 'Vitamines D3',
        'description': 'Gouttes quotidiennes',
        'frequency': '1x/jour',
      },
      {
        'name': 'Probiotiques',
        'description': 'Pour la digestion',
        'frequency': '2x/jour',
      },
      {
        'name': 'Crème hydratante',
        'description': 'Après le bain',
        'frequency': 'Après bain',
      },
    ];

    for (final treatmentData in sampleTreatments) {
      final treatment = TreatmentData(
        id: FirebaseService.generateId(),
        name: treatmentData['name']!,
        createdAt: DateTime.now().subtract(Duration(days: 7)),
        description: treatmentData['description'],
        frequency: treatmentData['frequency'],
      );
      await FirebaseService.addTreatment(treatment, childId: childId);
    }
  }

  static Future<void> _addSampleAppointments(String childId) async {
    final now = DateTime.now();
    
    final sampleAppointments = [
      {
        'title': 'Visite pédiatre',
        'date': now.add(const Duration(days: 3)),
        'description': 'Contrôle mensuel de croissance',
        'doctorName': 'Dr. Martin',
        'location': 'Cabinet médical Centre',
      },
      {
        'title': 'Vaccins',
        'date': now.add(const Duration(days: 14)),
        'description': 'Rappel vaccinations obligatoires',
        'doctorName': 'Dr. Dubois',
        'location': 'Centre PMI',
      },
      {
        'title': 'Suivi ophtalmologique',
        'date': now.add(const Duration(days: 21)),
        'description': 'Contrôle de la vue',
        'doctorName': 'Dr. Leroy',
        'location': 'Cabinet ophtalmologie',
      },
    ];

    for (final appointmentData in sampleAppointments) {
      final appointment = AppointmentData(
        id: FirebaseService.generateId(),
        title: appointmentData['title']! as String,
        date: appointmentData['date']! as DateTime,
        createdAt: DateTime.now(),
        description: appointmentData['description']! as String,
        doctorName: appointmentData['doctorName']! as String,
        location: appointmentData['location']! as String,
      );
      await FirebaseService.addAppointment(appointment, childId: childId);
    }
  }

  static Future<void> _addSampleTips() async {
    final userId = FirebaseService.currentUserId;
    if (userId == null) return;

    final sampleTips = [
      {
        'title': 'Comment bien préparer un biberon',
        'content': 'Toujours commencer par l\'eau puis ajouter la poudre. Respectez les proportions: 30ml d\'eau pour 1 mesurette de poudre. Mélangez délicatement en faisant tourner le biberon.',
        'category': 'alimentation',
        'tags': ['biberon', 'préparation', 'hygiène'],
      },
      {
        'title': 'Favoriser l\'endormissement',
        'content': 'Créez un rituel de coucher: bain tiède, massage doux, berceuse. Maintenez un environnement calme et une température de 18-20°C dans la chambre.',
        'category': 'sommeil',
        'tags': ['endormissement', 'rituel', 'température'],
      },
      {
        'title': 'Reconnaître les signes de déshydratation',
        'content': 'Surveillez la fontanelle creusée, les muqueuses sèches, moins de couches mouillées que d\'habitude. En cas de doute, consultez rapidement.',
        'category': 'santé',
        'tags': ['déshydratation', 'urgence', 'surveillance'],
      },
      {
        'title': 'Stimuler le développement moteur',
        'content': 'Placez bébé sur le ventre quelques minutes plusieurs fois par jour (sous surveillance). Proposez des objets colorés à saisir pour développer la préhension.',
        'category': 'développement',
        'tags': ['motricité', 'éveil', 'stimulation'],
      },
      {
        'title': 'Activités d\'éveil 0-3 mois',
        'content': 'Parlez beaucoup à votre bébé, chantez, lisez des histoires. Les contrastes noir et blanc stimulent la vue. Les mobiles musicaux développent l\'ouïe.',
        'category': 'activités',
        'tags': ['éveil', '0-3mois', 'stimulation'],
      },
    ];

    for (final tipData in sampleTips) {
      final tip = TipData(
        id: FirebaseService.generateId(),
        title: tipData['title']! as String,
        content: tipData['content']! as String,
        category: tipData['category']! as String,
        authorId: userId,
        createdAt: DateTime.now().subtract(Duration(days: DateTime.now().millisecond % 30)),
        tags: tipData['tags']! as List<String>,
        likes: DateTime.now().millisecond % 50,
      );
      await FirebaseService.addTip(tip);
    }
  }
}