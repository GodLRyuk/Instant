import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

Future<Map<String, String>> getCurrentAddress() async {
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    throw Exception("Location services are disabled.");
  }

  var permission = await Geolocator.checkPermission();

  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.denied) {
    throw Exception("Location permission was denied.");
  }
  if (permission == LocationPermission.deniedForever) {
    throw Exception("Location permissions are permanently denied.");
  }

  final position = await Geolocator.getCurrentPosition(
    desiredAccuracy: LocationAccuracy.best,
    timeLimit: const Duration(seconds: 15),
  );

  final placemarks = await placemarkFromCoordinates(
    position.latitude,
    position.longitude,
  );

  if (placemarks.isEmpty) {
    throw Exception("No address details were found for your location.");
  }

  final place = placemarks.first;
  final street = place.street?.trim().isNotEmpty == true
      ? place.street!.trim()
      : [
          place.subThoroughfare?.trim(),
          place.thoroughfare?.trim(),
        ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
  final locality = place.locality?.trim() ?? '';
  final subLocality = place.subLocality?.trim() ?? '';
  final placeName = place.name?.trim() ?? '';
  final nearestLandmark = [
    placeName,
    subLocality,
    place.thoroughfare?.trim() ?? '',
  ].firstWhere(
    (candidate) =>
        candidate.isNotEmpty &&
        candidate.toLowerCase() != street.toLowerCase() &&
        candidate.toLowerCase() != locality.toLowerCase(),
    orElse: () => '',
  );
  final addressParts = <String>[
    placeName,
    street,
    subLocality,
    locality,
    place.subAdministrativeArea?.trim() ?? '',
    place.administrativeArea?.trim() ?? '',
    place.postalCode?.trim() ?? '',
  ];
  final uniqueAddressParts = <String>[];
  for (final part in addressParts) {
    if (part.isNotEmpty &&
        !uniqueAddressParts.any(
          (existing) => existing.toLowerCase() == part.toLowerCase(),
        )) {
      uniqueAddressParts.add(part);
    }
  }

  return {
    "fullAddress": uniqueAddressParts.join(', '),
    "nearestLandmark": nearestLandmark,
    "city": locality.isNotEmpty
        ? locality
        : place.subAdministrativeArea?.trim() ?? "",
    "state": place.administrativeArea?.trim() ?? "",
    "pincode": place.postalCode?.trim() ?? "",
    "lat": position.latitude.toString(),
    "lng": position.longitude.toString(),
  };
}
