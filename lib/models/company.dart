class Company {
  final String id;
  final String name;
  final double lat;
  final double lon;
  final double numVehicles;

  Company(this.id, this.name, this.lat, this.lon, this.numVehicles);

  List<double> features() => [lat, lon, numVehicles];
}