import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Geographic name component (`short_name` / `long_name`) on an
/// [OrganizationAddress].
@immutable
final class AddressComponent {
  /// Creates an immutable [AddressComponent].
  const AddressComponent({this.shortName, this.longName});

  /// Parses an [AddressComponent] from JSON.
  factory AddressComponent.fromJson(Map<String, Object?> json) =>
      AddressComponent(
        shortName: readNullableString(json, 'short_name'),
        longName: readNullableString(json, 'long_name'),
      );

  final String? shortName;
  final String? longName;

  /// Serializes this [AddressComponent] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (shortName != null) 'short_name': shortName,
    if (longName != null) 'long_name': longName,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AddressComponent &&
          runtimeType == other.runtimeType &&
          shortName == other.shortName &&
          longName == other.longName;

  @override
  int get hashCode => Object.hash(shortName, longName);
}

/// Physical address metadata for an [Organization].
@immutable
final class OrganizationAddress {
  /// Creates an immutable [OrganizationAddress].
  const OrganizationAddress({
    this.formattedAddress,
    this.formattedLocality,
    this.placeId,
    this.latitude,
    this.longitude,
    this.administrativeAreaLevel1,
    this.locality,
    this.country,
  });

  /// Parses an [OrganizationAddress] from JSON.
  factory OrganizationAddress.fromJson(Map<String, Object?> json) =>
      OrganizationAddress(
        formattedAddress: readNullableString(json, 'formatted_address'),
        formattedLocality: readNullableString(json, 'formatted_locality'),
        placeId: readNullableString(json, 'place_id'),
        latitude: readNullableDouble(json, 'latitude'),
        longitude: readNullableDouble(json, 'longitude'),
        administrativeAreaLevel1: json['administrative_area_level_1'] == null
            ? null
            : AddressComponent.fromJson(
                asJsonMap(
                  json['administrative_area_level_1'],
                  context: 'administrative_area_level_1',
                ),
              ),
        locality: json['locality'] == null
            ? null
            : AddressComponent.fromJson(
                asJsonMap(json['locality'], context: 'locality'),
              ),
        country: json['country'] == null
            ? null
            : AddressComponent.fromJson(
                asJsonMap(json['country'], context: 'country'),
              ),
      );

  final String? formattedAddress;
  final String? formattedLocality;
  final String? placeId;
  final double? latitude;
  final double? longitude;
  final AddressComponent? administrativeAreaLevel1;
  final AddressComponent? locality;
  final AddressComponent? country;

  /// Serializes this address to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (formattedAddress != null) 'formatted_address': formattedAddress,
    if (formattedLocality != null) 'formatted_locality': formattedLocality,
    if (placeId != null) 'place_id': placeId,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    if (administrativeAreaLevel1 != null)
      'administrative_area_level_1': administrativeAreaLevel1!.toJson(),
    if (locality != null) 'locality': locality!.toJson(),
    if (country != null) 'country': country!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrganizationAddress &&
          runtimeType == other.runtimeType &&
          formattedAddress == other.formattedAddress &&
          formattedLocality == other.formattedLocality &&
          placeId == other.placeId &&
          latitude == other.latitude &&
          longitude == other.longitude &&
          administrativeAreaLevel1 == other.administrativeAreaLevel1 &&
          locality == other.locality &&
          country == other.country;

  @override
  int get hashCode => Object.hash(
    formattedAddress,
    formattedLocality,
    placeId,
    latitude,
    longitude,
    administrativeAreaLevel1,
    locality,
    country,
  );
}

/// Content partner or publisher organization (`Organization`).
@immutable
final class Organization {
  /// Creates an immutable [Organization].
  const Organization({
    required this.id,
    this.parentOrganizationId,
    this.name,
    this.description,
    this.email,
    this.phone,
    this.primaryLanguage,
    this.websiteUrl,
    this.address,
  });

  /// Parses an [Organization] from JSON.
  factory Organization.fromJson(Map<String, Object?> json) => Organization(
    id: readString(json, 'id'),
    parentOrganizationId: readNullableString(json, 'parent_organization_id'),
    name: readNullableString(json, 'name'),
    description: readNullableString(json, 'description'),
    email: readNullableString(json, 'email'),
    phone: readNullableString(json, 'phone'),
    primaryLanguage: readNullableString(json, 'primary_language'),
    websiteUrl: readNullableString(json, 'website_url'),
    address: json['address'] == null
        ? null
        : OrganizationAddress.fromJson(
            asJsonMap(json['address'], context: 'address'),
          ),
  );

  final String id;
  final String? parentOrganizationId;
  final String? name;
  final String? description;
  final String? email;
  final String? phone;
  final String? primaryLanguage;
  final String? websiteUrl;
  final OrganizationAddress? address;

  /// Serializes this [Organization] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    if (parentOrganizationId != null)
      'parent_organization_id': parentOrganizationId,
    if (name != null) 'name': name,
    if (description != null) 'description': description,
    if (email != null) 'email': email,
    if (phone != null) 'phone': phone,
    if (primaryLanguage != null) 'primary_language': primaryLanguage,
    if (websiteUrl != null) 'website_url': websiteUrl,
    if (address != null) 'address': address!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Organization &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          parentOrganizationId == other.parentOrganizationId &&
          name == other.name &&
          description == other.description &&
          email == other.email &&
          phone == other.phone &&
          primaryLanguage == other.primaryLanguage &&
          websiteUrl == other.websiteUrl &&
          address == other.address;

  @override
  int get hashCode => Object.hash(
    id,
    parentOrganizationId,
    name,
    description,
    email,
    phone,
    primaryLanguage,
    websiteUrl,
    address,
  );
}

/// Video playlist owned by an [Organization] (`Playlist` /
/// `PlaylistsSelection`).
///
/// Fields are optional to support `fields[]` sparse selection when listing
/// playlists with `page_size=*`.
@immutable
final class Playlist {
  /// Creates an immutable [Playlist].
  const Playlist({
    this.id,
    this.title,
    this.description,
    this.type,
    this.total,
    this.videos,
  });

  /// Parses a [Playlist] from JSON.
  factory Playlist.fromJson(Map<String, Object?> json) => Playlist(
    id: readNullableInt(json, 'id'),
    title: readNullableString(json, 'title'),
    description: readNullableString(json, 'description'),
    type: readNullableString(json, 'type'),
    total: readNullableInt(json, 'total'),
    videos: readNullableStringList(json, 'videos'),
  );

  final int? id;
  final String? title;
  final String? description;
  final String? type;
  final int? total;
  final List<String>? videos;

  /// Serializes non-null fields to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (id != null) 'id': id,
    if (title != null) 'title': title,
    if (description != null) 'description': description,
    if (type != null) 'type': type,
    if (total != null) 'total': total,
    if (videos != null) 'videos': videos,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Playlist &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          description == other.description &&
          type == other.type &&
          total == other.total &&
          listEquals(videos, other.videos);

  @override
  int get hashCode =>
      Object.hash(id, title, description, type, total, hashList(videos));
}
