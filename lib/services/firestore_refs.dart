import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreRefs {
  static final users = FirebaseFirestore.instance.collection('users');
  static final clubs = FirebaseFirestore.instance.collection('clubs');
  static final events = FirebaseFirestore.instance.collection('events');
}
