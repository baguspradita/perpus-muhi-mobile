import 'package:equatable/equatable.dart';

import 'user_entity.dart';

class AuthTokenEntity extends Equatable {
  final String accessToken;
  final String tokenType;
  final int expiresIn;
  final UserEntity? user;

  const AuthTokenEntity({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
    this.user,
  });

  factory AuthTokenEntity.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    return AuthTokenEntity(
      accessToken: json['token'] as String? ?? json['access_token'] as String? ?? '',
      tokenType: json['token_type'] as String? ?? 'bearer',
      expiresIn: json['expires_in'] as int? ?? 3600,
      user: rawUser is Map<String, dynamic>
          ? UserEntity.fromJson({'user': rawUser})
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': accessToken,
      'token_type': tokenType,
      'expires_in': expiresIn,
      if (user != null) 'user': user!.toJson(),
    };
  }

  @override
  List<Object?> get props => [accessToken, tokenType, expiresIn, user];
}