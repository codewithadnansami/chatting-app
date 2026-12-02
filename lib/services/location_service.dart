import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  Future<Map<String, String>> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return {'city': 'Unknown', 'state': 'Unknown'};
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return {'city': 'Unknown', 'state': 'Unknown'};
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return {'city': 'Unknown', 'state': 'Unknown'};
    }

    Position position = await Geolocator.getCurrentPosition();
    List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);

    if (placemarks.isNotEmpty) {
      Placemark place = placemarks[0];
      return {
        'city': place.locality ?? 'Unknown',
        'state': place.administrativeArea ?? 'Unknown',
      };
    }

    return {'city': 'Unknown', 'state': 'Unknown'};
  }
}
