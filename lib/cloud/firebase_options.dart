// Firebase proje ayarları (google-services.json'dan). Firebase'in Android anahtarı gizli değildir;
// veriler Firestore güvenlik kurallarıyla korunur.
import 'package:firebase_core/firebase_core.dart';

const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyCjeKrS-MK3JHfKhVbOn8S43_qrsAXmsVg',
  appId: '1:222519179462:android:f522bbbc91f912b4997fc7',
  messagingSenderId: '222519179462',
  projectId: 'ciftlik-pusulam',
  storageBucket: 'ciftlik-pusulam.firebasestorage.app',
);

/// Google ile giriş için web istemci kimliği (Firebase Authentication bunu ister).
const googleWebClientId = '222519179462-tltv80p5s4ge0i9fq964vsfan2vnigr5.apps.googleusercontent.com';
