// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'price_consent_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ConsentActor {

 String? get userId; String? get email; String? get name;
/// Create a copy of ConsentActor
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConsentActorCopyWith<ConsentActor> get copyWith => _$ConsentActorCopyWithImpl<ConsentActor>(this as ConsentActor, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConsentActor&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.email, email) || other.email == email)&&(identical(other.name, name) || other.name == name));
}


@override
int get hashCode => Object.hash(runtimeType,userId,email,name);

@override
String toString() {
  return 'ConsentActor(userId: $userId, email: $email, name: $name)';
}


}

/// @nodoc
abstract mixin class $ConsentActorCopyWith<$Res>  {
  factory $ConsentActorCopyWith(ConsentActor value, $Res Function(ConsentActor) _then) = _$ConsentActorCopyWithImpl;
@useResult
$Res call({
 String? userId, String? email, String? name
});




}
/// @nodoc
class _$ConsentActorCopyWithImpl<$Res>
    implements $ConsentActorCopyWith<$Res> {
  _$ConsentActorCopyWithImpl(this._self, this._then);

  final ConsentActor _self;
  final $Res Function(ConsentActor) _then;

/// Create a copy of ConsentActor
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = freezed,Object? email = freezed,Object? name = freezed,}) {
  return _then(_self.copyWith(
userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ConsentActor].
extension ConsentActorPatterns on ConsentActor {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConsentActor value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConsentActor() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConsentActor value)  $default,){
final _that = this;
switch (_that) {
case _ConsentActor():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConsentActor value)?  $default,){
final _that = this;
switch (_that) {
case _ConsentActor() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? userId,  String? email,  String? name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConsentActor() when $default != null:
return $default(_that.userId,_that.email,_that.name);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? userId,  String? email,  String? name)  $default,) {final _that = this;
switch (_that) {
case _ConsentActor():
return $default(_that.userId,_that.email,_that.name);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? userId,  String? email,  String? name)?  $default,) {final _that = this;
switch (_that) {
case _ConsentActor() when $default != null:
return $default(_that.userId,_that.email,_that.name);case _:
  return null;

}
}

}

/// @nodoc


class _ConsentActor implements ConsentActor {
  const _ConsentActor({this.userId, this.email, this.name});
  

@override final  String? userId;
@override final  String? email;
@override final  String? name;

/// Create a copy of ConsentActor
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConsentActorCopyWith<_ConsentActor> get copyWith => __$ConsentActorCopyWithImpl<_ConsentActor>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConsentActor&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.email, email) || other.email == email)&&(identical(other.name, name) || other.name == name));
}


@override
int get hashCode => Object.hash(runtimeType,userId,email,name);

@override
String toString() {
  return 'ConsentActor(userId: $userId, email: $email, name: $name)';
}


}

/// @nodoc
abstract mixin class _$ConsentActorCopyWith<$Res> implements $ConsentActorCopyWith<$Res> {
  factory _$ConsentActorCopyWith(_ConsentActor value, $Res Function(_ConsentActor) _then) = __$ConsentActorCopyWithImpl;
@override @useResult
$Res call({
 String? userId, String? email, String? name
});




}
/// @nodoc
class __$ConsentActorCopyWithImpl<$Res>
    implements _$ConsentActorCopyWith<$Res> {
  __$ConsentActorCopyWithImpl(this._self, this._then);

  final _ConsentActor _self;
  final $Res Function(_ConsentActor) _then;

/// Create a copy of ConsentActor
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = freezed,Object? email = freezed,Object? name = freezed,}) {
  return _then(_ConsentActor(
userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$ConsentSummary {

 int get total; int get consented; int get declined; int get pending; int get noResponse;
/// Create a copy of ConsentSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConsentSummaryCopyWith<ConsentSummary> get copyWith => _$ConsentSummaryCopyWithImpl<ConsentSummary>(this as ConsentSummary, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConsentSummary&&(identical(other.total, total) || other.total == total)&&(identical(other.consented, consented) || other.consented == consented)&&(identical(other.declined, declined) || other.declined == declined)&&(identical(other.pending, pending) || other.pending == pending)&&(identical(other.noResponse, noResponse) || other.noResponse == noResponse));
}


@override
int get hashCode => Object.hash(runtimeType,total,consented,declined,pending,noResponse);

@override
String toString() {
  return 'ConsentSummary(total: $total, consented: $consented, declined: $declined, pending: $pending, noResponse: $noResponse)';
}


}

/// @nodoc
abstract mixin class $ConsentSummaryCopyWith<$Res>  {
  factory $ConsentSummaryCopyWith(ConsentSummary value, $Res Function(ConsentSummary) _then) = _$ConsentSummaryCopyWithImpl;
@useResult
$Res call({
 int total, int consented, int declined, int pending, int noResponse
});




}
/// @nodoc
class _$ConsentSummaryCopyWithImpl<$Res>
    implements $ConsentSummaryCopyWith<$Res> {
  _$ConsentSummaryCopyWithImpl(this._self, this._then);

  final ConsentSummary _self;
  final $Res Function(ConsentSummary) _then;

/// Create a copy of ConsentSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? total = null,Object? consented = null,Object? declined = null,Object? pending = null,Object? noResponse = null,}) {
  return _then(_self.copyWith(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,consented: null == consented ? _self.consented : consented // ignore: cast_nullable_to_non_nullable
as int,declined: null == declined ? _self.declined : declined // ignore: cast_nullable_to_non_nullable
as int,pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as int,noResponse: null == noResponse ? _self.noResponse : noResponse // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ConsentSummary].
extension ConsentSummaryPatterns on ConsentSummary {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConsentSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConsentSummary() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConsentSummary value)  $default,){
final _that = this;
switch (_that) {
case _ConsentSummary():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConsentSummary value)?  $default,){
final _that = this;
switch (_that) {
case _ConsentSummary() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int total,  int consented,  int declined,  int pending,  int noResponse)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConsentSummary() when $default != null:
return $default(_that.total,_that.consented,_that.declined,_that.pending,_that.noResponse);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int total,  int consented,  int declined,  int pending,  int noResponse)  $default,) {final _that = this;
switch (_that) {
case _ConsentSummary():
return $default(_that.total,_that.consented,_that.declined,_that.pending,_that.noResponse);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int total,  int consented,  int declined,  int pending,  int noResponse)?  $default,) {final _that = this;
switch (_that) {
case _ConsentSummary() when $default != null:
return $default(_that.total,_that.consented,_that.declined,_that.pending,_that.noResponse);case _:
  return null;

}
}

}

/// @nodoc


class _ConsentSummary implements ConsentSummary {
  const _ConsentSummary({this.total = 0, this.consented = 0, this.declined = 0, this.pending = 0, this.noResponse = 0});
  

@override@JsonKey() final  int total;
@override@JsonKey() final  int consented;
@override@JsonKey() final  int declined;
@override@JsonKey() final  int pending;
@override@JsonKey() final  int noResponse;

/// Create a copy of ConsentSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConsentSummaryCopyWith<_ConsentSummary> get copyWith => __$ConsentSummaryCopyWithImpl<_ConsentSummary>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConsentSummary&&(identical(other.total, total) || other.total == total)&&(identical(other.consented, consented) || other.consented == consented)&&(identical(other.declined, declined) || other.declined == declined)&&(identical(other.pending, pending) || other.pending == pending)&&(identical(other.noResponse, noResponse) || other.noResponse == noResponse));
}


@override
int get hashCode => Object.hash(runtimeType,total,consented,declined,pending,noResponse);

@override
String toString() {
  return 'ConsentSummary(total: $total, consented: $consented, declined: $declined, pending: $pending, noResponse: $noResponse)';
}


}

/// @nodoc
abstract mixin class _$ConsentSummaryCopyWith<$Res> implements $ConsentSummaryCopyWith<$Res> {
  factory _$ConsentSummaryCopyWith(_ConsentSummary value, $Res Function(_ConsentSummary) _then) = __$ConsentSummaryCopyWithImpl;
@override @useResult
$Res call({
 int total, int consented, int declined, int pending, int noResponse
});




}
/// @nodoc
class __$ConsentSummaryCopyWithImpl<$Res>
    implements _$ConsentSummaryCopyWith<$Res> {
  __$ConsentSummaryCopyWithImpl(this._self, this._then);

  final _ConsentSummary _self;
  final $Res Function(_ConsentSummary) _then;

/// Create a copy of ConsentSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? total = null,Object? consented = null,Object? declined = null,Object? pending = null,Object? noResponse = null,}) {
  return _then(_ConsentSummary(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,consented: null == consented ? _self.consented : consented // ignore: cast_nullable_to_non_nullable
as int,declined: null == declined ? _self.declined : declined // ignore: cast_nullable_to_non_nullable
as int,pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as int,noResponse: null == noResponse ? _self.noResponse : noResponse // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$PriceChangeCampaignItem {

 String get id; String get title; String get description; DateTime? get effectiveDate; String get source; List<String> get supportItemNumbers; List<String> get affectedClientIds; String get status; ConsentSummary get consentSummary; ConsentActor? get createdBy; ConsentActor? get sentBy; DateTime? get sentAt; ConsentActor? get closedBy; DateTime? get closedAt; String? get closeReason; DateTime? get createdAt;
/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PriceChangeCampaignItemCopyWith<PriceChangeCampaignItem> get copyWith => _$PriceChangeCampaignItemCopyWithImpl<PriceChangeCampaignItem>(this as PriceChangeCampaignItem, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PriceChangeCampaignItem&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.effectiveDate, effectiveDate) || other.effectiveDate == effectiveDate)&&(identical(other.source, source) || other.source == source)&&const DeepCollectionEquality().equals(other.supportItemNumbers, supportItemNumbers)&&const DeepCollectionEquality().equals(other.affectedClientIds, affectedClientIds)&&(identical(other.status, status) || other.status == status)&&(identical(other.consentSummary, consentSummary) || other.consentSummary == consentSummary)&&(identical(other.createdBy, createdBy) || other.createdBy == createdBy)&&(identical(other.sentBy, sentBy) || other.sentBy == sentBy)&&(identical(other.sentAt, sentAt) || other.sentAt == sentAt)&&(identical(other.closedBy, closedBy) || other.closedBy == closedBy)&&(identical(other.closedAt, closedAt) || other.closedAt == closedAt)&&(identical(other.closeReason, closeReason) || other.closeReason == closeReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,description,effectiveDate,source,const DeepCollectionEquality().hash(supportItemNumbers),const DeepCollectionEquality().hash(affectedClientIds),status,consentSummary,createdBy,sentBy,sentAt,closedBy,closedAt,closeReason,createdAt);

@override
String toString() {
  return 'PriceChangeCampaignItem(id: $id, title: $title, description: $description, effectiveDate: $effectiveDate, source: $source, supportItemNumbers: $supportItemNumbers, affectedClientIds: $affectedClientIds, status: $status, consentSummary: $consentSummary, createdBy: $createdBy, sentBy: $sentBy, sentAt: $sentAt, closedBy: $closedBy, closedAt: $closedAt, closeReason: $closeReason, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $PriceChangeCampaignItemCopyWith<$Res>  {
  factory $PriceChangeCampaignItemCopyWith(PriceChangeCampaignItem value, $Res Function(PriceChangeCampaignItem) _then) = _$PriceChangeCampaignItemCopyWithImpl;
@useResult
$Res call({
 String id, String title, String description, DateTime? effectiveDate, String source, List<String> supportItemNumbers, List<String> affectedClientIds, String status, ConsentSummary consentSummary, ConsentActor? createdBy, ConsentActor? sentBy, DateTime? sentAt, ConsentActor? closedBy, DateTime? closedAt, String? closeReason, DateTime? createdAt
});


$ConsentSummaryCopyWith<$Res> get consentSummary;$ConsentActorCopyWith<$Res>? get createdBy;$ConsentActorCopyWith<$Res>? get sentBy;$ConsentActorCopyWith<$Res>? get closedBy;

}
/// @nodoc
class _$PriceChangeCampaignItemCopyWithImpl<$Res>
    implements $PriceChangeCampaignItemCopyWith<$Res> {
  _$PriceChangeCampaignItemCopyWithImpl(this._self, this._then);

  final PriceChangeCampaignItem _self;
  final $Res Function(PriceChangeCampaignItem) _then;

/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? description = null,Object? effectiveDate = freezed,Object? source = null,Object? supportItemNumbers = null,Object? affectedClientIds = null,Object? status = null,Object? consentSummary = null,Object? createdBy = freezed,Object? sentBy = freezed,Object? sentAt = freezed,Object? closedBy = freezed,Object? closedAt = freezed,Object? closeReason = freezed,Object? createdAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,effectiveDate: freezed == effectiveDate ? _self.effectiveDate : effectiveDate // ignore: cast_nullable_to_non_nullable
as DateTime?,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,supportItemNumbers: null == supportItemNumbers ? _self.supportItemNumbers : supportItemNumbers // ignore: cast_nullable_to_non_nullable
as List<String>,affectedClientIds: null == affectedClientIds ? _self.affectedClientIds : affectedClientIds // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,consentSummary: null == consentSummary ? _self.consentSummary : consentSummary // ignore: cast_nullable_to_non_nullable
as ConsentSummary,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as ConsentActor?,sentBy: freezed == sentBy ? _self.sentBy : sentBy // ignore: cast_nullable_to_non_nullable
as ConsentActor?,sentAt: freezed == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as DateTime?,closedBy: freezed == closedBy ? _self.closedBy : closedBy // ignore: cast_nullable_to_non_nullable
as ConsentActor?,closedAt: freezed == closedAt ? _self.closedAt : closedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,closeReason: freezed == closeReason ? _self.closeReason : closeReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentSummaryCopyWith<$Res> get consentSummary {
  
  return $ConsentSummaryCopyWith<$Res>(_self.consentSummary, (value) {
    return _then(_self.copyWith(consentSummary: value));
  });
}/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentActorCopyWith<$Res>? get createdBy {
    if (_self.createdBy == null) {
    return null;
  }

  return $ConsentActorCopyWith<$Res>(_self.createdBy!, (value) {
    return _then(_self.copyWith(createdBy: value));
  });
}/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentActorCopyWith<$Res>? get sentBy {
    if (_self.sentBy == null) {
    return null;
  }

  return $ConsentActorCopyWith<$Res>(_self.sentBy!, (value) {
    return _then(_self.copyWith(sentBy: value));
  });
}/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentActorCopyWith<$Res>? get closedBy {
    if (_self.closedBy == null) {
    return null;
  }

  return $ConsentActorCopyWith<$Res>(_self.closedBy!, (value) {
    return _then(_self.copyWith(closedBy: value));
  });
}
}


/// Adds pattern-matching-related methods to [PriceChangeCampaignItem].
extension PriceChangeCampaignItemPatterns on PriceChangeCampaignItem {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PriceChangeCampaignItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PriceChangeCampaignItem() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PriceChangeCampaignItem value)  $default,){
final _that = this;
switch (_that) {
case _PriceChangeCampaignItem():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PriceChangeCampaignItem value)?  $default,){
final _that = this;
switch (_that) {
case _PriceChangeCampaignItem() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String description,  DateTime? effectiveDate,  String source,  List<String> supportItemNumbers,  List<String> affectedClientIds,  String status,  ConsentSummary consentSummary,  ConsentActor? createdBy,  ConsentActor? sentBy,  DateTime? sentAt,  ConsentActor? closedBy,  DateTime? closedAt,  String? closeReason,  DateTime? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PriceChangeCampaignItem() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.effectiveDate,_that.source,_that.supportItemNumbers,_that.affectedClientIds,_that.status,_that.consentSummary,_that.createdBy,_that.sentBy,_that.sentAt,_that.closedBy,_that.closedAt,_that.closeReason,_that.createdAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String description,  DateTime? effectiveDate,  String source,  List<String> supportItemNumbers,  List<String> affectedClientIds,  String status,  ConsentSummary consentSummary,  ConsentActor? createdBy,  ConsentActor? sentBy,  DateTime? sentAt,  ConsentActor? closedBy,  DateTime? closedAt,  String? closeReason,  DateTime? createdAt)  $default,) {final _that = this;
switch (_that) {
case _PriceChangeCampaignItem():
return $default(_that.id,_that.title,_that.description,_that.effectiveDate,_that.source,_that.supportItemNumbers,_that.affectedClientIds,_that.status,_that.consentSummary,_that.createdBy,_that.sentBy,_that.sentAt,_that.closedBy,_that.closedAt,_that.closeReason,_that.createdAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String description,  DateTime? effectiveDate,  String source,  List<String> supportItemNumbers,  List<String> affectedClientIds,  String status,  ConsentSummary consentSummary,  ConsentActor? createdBy,  ConsentActor? sentBy,  DateTime? sentAt,  ConsentActor? closedBy,  DateTime? closedAt,  String? closeReason,  DateTime? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _PriceChangeCampaignItem() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.effectiveDate,_that.source,_that.supportItemNumbers,_that.affectedClientIds,_that.status,_that.consentSummary,_that.createdBy,_that.sentBy,_that.sentAt,_that.closedBy,_that.closedAt,_that.closeReason,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc


class _PriceChangeCampaignItem extends PriceChangeCampaignItem {
  const _PriceChangeCampaignItem({required this.id, required this.title, required this.description, this.effectiveDate, this.source = 'business_decision', final  List<String> supportItemNumbers = const <String>[], final  List<String> affectedClientIds = const <String>[], this.status = 'draft', this.consentSummary = const ConsentSummary(), this.createdBy, this.sentBy, this.sentAt, this.closedBy, this.closedAt, this.closeReason, this.createdAt}): _supportItemNumbers = supportItemNumbers,_affectedClientIds = affectedClientIds,super._();
  

@override final  String id;
@override final  String title;
@override final  String description;
@override final  DateTime? effectiveDate;
@override@JsonKey() final  String source;
 final  List<String> _supportItemNumbers;
@override@JsonKey() List<String> get supportItemNumbers {
  if (_supportItemNumbers is EqualUnmodifiableListView) return _supportItemNumbers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_supportItemNumbers);
}

 final  List<String> _affectedClientIds;
@override@JsonKey() List<String> get affectedClientIds {
  if (_affectedClientIds is EqualUnmodifiableListView) return _affectedClientIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_affectedClientIds);
}

@override@JsonKey() final  String status;
@override@JsonKey() final  ConsentSummary consentSummary;
@override final  ConsentActor? createdBy;
@override final  ConsentActor? sentBy;
@override final  DateTime? sentAt;
@override final  ConsentActor? closedBy;
@override final  DateTime? closedAt;
@override final  String? closeReason;
@override final  DateTime? createdAt;

/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PriceChangeCampaignItemCopyWith<_PriceChangeCampaignItem> get copyWith => __$PriceChangeCampaignItemCopyWithImpl<_PriceChangeCampaignItem>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PriceChangeCampaignItem&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.effectiveDate, effectiveDate) || other.effectiveDate == effectiveDate)&&(identical(other.source, source) || other.source == source)&&const DeepCollectionEquality().equals(other._supportItemNumbers, _supportItemNumbers)&&const DeepCollectionEquality().equals(other._affectedClientIds, _affectedClientIds)&&(identical(other.status, status) || other.status == status)&&(identical(other.consentSummary, consentSummary) || other.consentSummary == consentSummary)&&(identical(other.createdBy, createdBy) || other.createdBy == createdBy)&&(identical(other.sentBy, sentBy) || other.sentBy == sentBy)&&(identical(other.sentAt, sentAt) || other.sentAt == sentAt)&&(identical(other.closedBy, closedBy) || other.closedBy == closedBy)&&(identical(other.closedAt, closedAt) || other.closedAt == closedAt)&&(identical(other.closeReason, closeReason) || other.closeReason == closeReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,description,effectiveDate,source,const DeepCollectionEquality().hash(_supportItemNumbers),const DeepCollectionEquality().hash(_affectedClientIds),status,consentSummary,createdBy,sentBy,sentAt,closedBy,closedAt,closeReason,createdAt);

@override
String toString() {
  return 'PriceChangeCampaignItem(id: $id, title: $title, description: $description, effectiveDate: $effectiveDate, source: $source, supportItemNumbers: $supportItemNumbers, affectedClientIds: $affectedClientIds, status: $status, consentSummary: $consentSummary, createdBy: $createdBy, sentBy: $sentBy, sentAt: $sentAt, closedBy: $closedBy, closedAt: $closedAt, closeReason: $closeReason, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$PriceChangeCampaignItemCopyWith<$Res> implements $PriceChangeCampaignItemCopyWith<$Res> {
  factory _$PriceChangeCampaignItemCopyWith(_PriceChangeCampaignItem value, $Res Function(_PriceChangeCampaignItem) _then) = __$PriceChangeCampaignItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String description, DateTime? effectiveDate, String source, List<String> supportItemNumbers, List<String> affectedClientIds, String status, ConsentSummary consentSummary, ConsentActor? createdBy, ConsentActor? sentBy, DateTime? sentAt, ConsentActor? closedBy, DateTime? closedAt, String? closeReason, DateTime? createdAt
});


@override $ConsentSummaryCopyWith<$Res> get consentSummary;@override $ConsentActorCopyWith<$Res>? get createdBy;@override $ConsentActorCopyWith<$Res>? get sentBy;@override $ConsentActorCopyWith<$Res>? get closedBy;

}
/// @nodoc
class __$PriceChangeCampaignItemCopyWithImpl<$Res>
    implements _$PriceChangeCampaignItemCopyWith<$Res> {
  __$PriceChangeCampaignItemCopyWithImpl(this._self, this._then);

  final _PriceChangeCampaignItem _self;
  final $Res Function(_PriceChangeCampaignItem) _then;

/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? description = null,Object? effectiveDate = freezed,Object? source = null,Object? supportItemNumbers = null,Object? affectedClientIds = null,Object? status = null,Object? consentSummary = null,Object? createdBy = freezed,Object? sentBy = freezed,Object? sentAt = freezed,Object? closedBy = freezed,Object? closedAt = freezed,Object? closeReason = freezed,Object? createdAt = freezed,}) {
  return _then(_PriceChangeCampaignItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,effectiveDate: freezed == effectiveDate ? _self.effectiveDate : effectiveDate // ignore: cast_nullable_to_non_nullable
as DateTime?,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,supportItemNumbers: null == supportItemNumbers ? _self._supportItemNumbers : supportItemNumbers // ignore: cast_nullable_to_non_nullable
as List<String>,affectedClientIds: null == affectedClientIds ? _self._affectedClientIds : affectedClientIds // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,consentSummary: null == consentSummary ? _self.consentSummary : consentSummary // ignore: cast_nullable_to_non_nullable
as ConsentSummary,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as ConsentActor?,sentBy: freezed == sentBy ? _self.sentBy : sentBy // ignore: cast_nullable_to_non_nullable
as ConsentActor?,sentAt: freezed == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as DateTime?,closedBy: freezed == closedBy ? _self.closedBy : closedBy // ignore: cast_nullable_to_non_nullable
as ConsentActor?,closedAt: freezed == closedAt ? _self.closedAt : closedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,closeReason: freezed == closeReason ? _self.closeReason : closeReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentSummaryCopyWith<$Res> get consentSummary {
  
  return $ConsentSummaryCopyWith<$Res>(_self.consentSummary, (value) {
    return _then(_self.copyWith(consentSummary: value));
  });
}/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentActorCopyWith<$Res>? get createdBy {
    if (_self.createdBy == null) {
    return null;
  }

  return $ConsentActorCopyWith<$Res>(_self.createdBy!, (value) {
    return _then(_self.copyWith(createdBy: value));
  });
}/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentActorCopyWith<$Res>? get sentBy {
    if (_self.sentBy == null) {
    return null;
  }

  return $ConsentActorCopyWith<$Res>(_self.sentBy!, (value) {
    return _then(_self.copyWith(sentBy: value));
  });
}/// Create a copy of PriceChangeCampaignItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentActorCopyWith<$Res>? get closedBy {
    if (_self.closedBy == null) {
    return null;
  }

  return $ConsentActorCopyWith<$Res>(_self.closedBy!, (value) {
    return _then(_self.copyWith(closedBy: value));
  });
}
}

/// @nodoc
mixin _$ConsentRow {

 String get id; String get clientId; String? get clientName; String get status; String? get method; DateTime? get consentedAt; DateTime? get respondedAt; DateTime? get notifiedAt; ConsentActor? get recordedBy; String? get evidenceNote;
/// Create a copy of ConsentRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConsentRowCopyWith<ConsentRow> get copyWith => _$ConsentRowCopyWithImpl<ConsentRow>(this as ConsentRow, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConsentRow&&(identical(other.id, id) || other.id == id)&&(identical(other.clientId, clientId) || other.clientId == clientId)&&(identical(other.clientName, clientName) || other.clientName == clientName)&&(identical(other.status, status) || other.status == status)&&(identical(other.method, method) || other.method == method)&&(identical(other.consentedAt, consentedAt) || other.consentedAt == consentedAt)&&(identical(other.respondedAt, respondedAt) || other.respondedAt == respondedAt)&&(identical(other.notifiedAt, notifiedAt) || other.notifiedAt == notifiedAt)&&(identical(other.recordedBy, recordedBy) || other.recordedBy == recordedBy)&&(identical(other.evidenceNote, evidenceNote) || other.evidenceNote == evidenceNote));
}


@override
int get hashCode => Object.hash(runtimeType,id,clientId,clientName,status,method,consentedAt,respondedAt,notifiedAt,recordedBy,evidenceNote);

@override
String toString() {
  return 'ConsentRow(id: $id, clientId: $clientId, clientName: $clientName, status: $status, method: $method, consentedAt: $consentedAt, respondedAt: $respondedAt, notifiedAt: $notifiedAt, recordedBy: $recordedBy, evidenceNote: $evidenceNote)';
}


}

/// @nodoc
abstract mixin class $ConsentRowCopyWith<$Res>  {
  factory $ConsentRowCopyWith(ConsentRow value, $Res Function(ConsentRow) _then) = _$ConsentRowCopyWithImpl;
@useResult
$Res call({
 String id, String clientId, String? clientName, String status, String? method, DateTime? consentedAt, DateTime? respondedAt, DateTime? notifiedAt, ConsentActor? recordedBy, String? evidenceNote
});


$ConsentActorCopyWith<$Res>? get recordedBy;

}
/// @nodoc
class _$ConsentRowCopyWithImpl<$Res>
    implements $ConsentRowCopyWith<$Res> {
  _$ConsentRowCopyWithImpl(this._self, this._then);

  final ConsentRow _self;
  final $Res Function(ConsentRow) _then;

/// Create a copy of ConsentRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? clientId = null,Object? clientName = freezed,Object? status = null,Object? method = freezed,Object? consentedAt = freezed,Object? respondedAt = freezed,Object? notifiedAt = freezed,Object? recordedBy = freezed,Object? evidenceNote = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clientId: null == clientId ? _self.clientId : clientId // ignore: cast_nullable_to_non_nullable
as String,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,method: freezed == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String?,consentedAt: freezed == consentedAt ? _self.consentedAt : consentedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,respondedAt: freezed == respondedAt ? _self.respondedAt : respondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,notifiedAt: freezed == notifiedAt ? _self.notifiedAt : notifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,recordedBy: freezed == recordedBy ? _self.recordedBy : recordedBy // ignore: cast_nullable_to_non_nullable
as ConsentActor?,evidenceNote: freezed == evidenceNote ? _self.evidenceNote : evidenceNote // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of ConsentRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentActorCopyWith<$Res>? get recordedBy {
    if (_self.recordedBy == null) {
    return null;
  }

  return $ConsentActorCopyWith<$Res>(_self.recordedBy!, (value) {
    return _then(_self.copyWith(recordedBy: value));
  });
}
}


/// Adds pattern-matching-related methods to [ConsentRow].
extension ConsentRowPatterns on ConsentRow {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConsentRow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConsentRow() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConsentRow value)  $default,){
final _that = this;
switch (_that) {
case _ConsentRow():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConsentRow value)?  $default,){
final _that = this;
switch (_that) {
case _ConsentRow() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String clientId,  String? clientName,  String status,  String? method,  DateTime? consentedAt,  DateTime? respondedAt,  DateTime? notifiedAt,  ConsentActor? recordedBy,  String? evidenceNote)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConsentRow() when $default != null:
return $default(_that.id,_that.clientId,_that.clientName,_that.status,_that.method,_that.consentedAt,_that.respondedAt,_that.notifiedAt,_that.recordedBy,_that.evidenceNote);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String clientId,  String? clientName,  String status,  String? method,  DateTime? consentedAt,  DateTime? respondedAt,  DateTime? notifiedAt,  ConsentActor? recordedBy,  String? evidenceNote)  $default,) {final _that = this;
switch (_that) {
case _ConsentRow():
return $default(_that.id,_that.clientId,_that.clientName,_that.status,_that.method,_that.consentedAt,_that.respondedAt,_that.notifiedAt,_that.recordedBy,_that.evidenceNote);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String clientId,  String? clientName,  String status,  String? method,  DateTime? consentedAt,  DateTime? respondedAt,  DateTime? notifiedAt,  ConsentActor? recordedBy,  String? evidenceNote)?  $default,) {final _that = this;
switch (_that) {
case _ConsentRow() when $default != null:
return $default(_that.id,_that.clientId,_that.clientName,_that.status,_that.method,_that.consentedAt,_that.respondedAt,_that.notifiedAt,_that.recordedBy,_that.evidenceNote);case _:
  return null;

}
}

}

/// @nodoc


class _ConsentRow implements ConsentRow {
  const _ConsentRow({required this.id, required this.clientId, this.clientName, this.status = 'pending', this.method, this.consentedAt, this.respondedAt, this.notifiedAt, this.recordedBy, this.evidenceNote});
  

@override final  String id;
@override final  String clientId;
@override final  String? clientName;
@override@JsonKey() final  String status;
@override final  String? method;
@override final  DateTime? consentedAt;
@override final  DateTime? respondedAt;
@override final  DateTime? notifiedAt;
@override final  ConsentActor? recordedBy;
@override final  String? evidenceNote;

/// Create a copy of ConsentRow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConsentRowCopyWith<_ConsentRow> get copyWith => __$ConsentRowCopyWithImpl<_ConsentRow>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConsentRow&&(identical(other.id, id) || other.id == id)&&(identical(other.clientId, clientId) || other.clientId == clientId)&&(identical(other.clientName, clientName) || other.clientName == clientName)&&(identical(other.status, status) || other.status == status)&&(identical(other.method, method) || other.method == method)&&(identical(other.consentedAt, consentedAt) || other.consentedAt == consentedAt)&&(identical(other.respondedAt, respondedAt) || other.respondedAt == respondedAt)&&(identical(other.notifiedAt, notifiedAt) || other.notifiedAt == notifiedAt)&&(identical(other.recordedBy, recordedBy) || other.recordedBy == recordedBy)&&(identical(other.evidenceNote, evidenceNote) || other.evidenceNote == evidenceNote));
}


@override
int get hashCode => Object.hash(runtimeType,id,clientId,clientName,status,method,consentedAt,respondedAt,notifiedAt,recordedBy,evidenceNote);

@override
String toString() {
  return 'ConsentRow(id: $id, clientId: $clientId, clientName: $clientName, status: $status, method: $method, consentedAt: $consentedAt, respondedAt: $respondedAt, notifiedAt: $notifiedAt, recordedBy: $recordedBy, evidenceNote: $evidenceNote)';
}


}

/// @nodoc
abstract mixin class _$ConsentRowCopyWith<$Res> implements $ConsentRowCopyWith<$Res> {
  factory _$ConsentRowCopyWith(_ConsentRow value, $Res Function(_ConsentRow) _then) = __$ConsentRowCopyWithImpl;
@override @useResult
$Res call({
 String id, String clientId, String? clientName, String status, String? method, DateTime? consentedAt, DateTime? respondedAt, DateTime? notifiedAt, ConsentActor? recordedBy, String? evidenceNote
});


@override $ConsentActorCopyWith<$Res>? get recordedBy;

}
/// @nodoc
class __$ConsentRowCopyWithImpl<$Res>
    implements _$ConsentRowCopyWith<$Res> {
  __$ConsentRowCopyWithImpl(this._self, this._then);

  final _ConsentRow _self;
  final $Res Function(_ConsentRow) _then;

/// Create a copy of ConsentRow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? clientId = null,Object? clientName = freezed,Object? status = null,Object? method = freezed,Object? consentedAt = freezed,Object? respondedAt = freezed,Object? notifiedAt = freezed,Object? recordedBy = freezed,Object? evidenceNote = freezed,}) {
  return _then(_ConsentRow(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clientId: null == clientId ? _self.clientId : clientId // ignore: cast_nullable_to_non_nullable
as String,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,method: freezed == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String?,consentedAt: freezed == consentedAt ? _self.consentedAt : consentedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,respondedAt: freezed == respondedAt ? _self.respondedAt : respondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,notifiedAt: freezed == notifiedAt ? _self.notifiedAt : notifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,recordedBy: freezed == recordedBy ? _self.recordedBy : recordedBy // ignore: cast_nullable_to_non_nullable
as ConsentActor?,evidenceNote: freezed == evidenceNote ? _self.evidenceNote : evidenceNote // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of ConsentRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentActorCopyWith<$Res>? get recordedBy {
    if (_self.recordedBy == null) {
    return null;
  }

  return $ConsentActorCopyWith<$Res>(_self.recordedBy!, (value) {
    return _then(_self.copyWith(recordedBy: value));
  });
}
}

/// @nodoc
mixin _$CampaignDetail {

 PriceChangeCampaignItem get campaign; List<ConsentRow> get consents;
/// Create a copy of CampaignDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CampaignDetailCopyWith<CampaignDetail> get copyWith => _$CampaignDetailCopyWithImpl<CampaignDetail>(this as CampaignDetail, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CampaignDetail&&(identical(other.campaign, campaign) || other.campaign == campaign)&&const DeepCollectionEquality().equals(other.consents, consents));
}


@override
int get hashCode => Object.hash(runtimeType,campaign,const DeepCollectionEquality().hash(consents));

@override
String toString() {
  return 'CampaignDetail(campaign: $campaign, consents: $consents)';
}


}

/// @nodoc
abstract mixin class $CampaignDetailCopyWith<$Res>  {
  factory $CampaignDetailCopyWith(CampaignDetail value, $Res Function(CampaignDetail) _then) = _$CampaignDetailCopyWithImpl;
@useResult
$Res call({
 PriceChangeCampaignItem campaign, List<ConsentRow> consents
});


$PriceChangeCampaignItemCopyWith<$Res> get campaign;

}
/// @nodoc
class _$CampaignDetailCopyWithImpl<$Res>
    implements $CampaignDetailCopyWith<$Res> {
  _$CampaignDetailCopyWithImpl(this._self, this._then);

  final CampaignDetail _self;
  final $Res Function(CampaignDetail) _then;

/// Create a copy of CampaignDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? campaign = null,Object? consents = null,}) {
  return _then(_self.copyWith(
campaign: null == campaign ? _self.campaign : campaign // ignore: cast_nullable_to_non_nullable
as PriceChangeCampaignItem,consents: null == consents ? _self.consents : consents // ignore: cast_nullable_to_non_nullable
as List<ConsentRow>,
  ));
}
/// Create a copy of CampaignDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PriceChangeCampaignItemCopyWith<$Res> get campaign {
  
  return $PriceChangeCampaignItemCopyWith<$Res>(_self.campaign, (value) {
    return _then(_self.copyWith(campaign: value));
  });
}
}


/// Adds pattern-matching-related methods to [CampaignDetail].
extension CampaignDetailPatterns on CampaignDetail {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CampaignDetail value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CampaignDetail() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CampaignDetail value)  $default,){
final _that = this;
switch (_that) {
case _CampaignDetail():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CampaignDetail value)?  $default,){
final _that = this;
switch (_that) {
case _CampaignDetail() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PriceChangeCampaignItem campaign,  List<ConsentRow> consents)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CampaignDetail() when $default != null:
return $default(_that.campaign,_that.consents);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PriceChangeCampaignItem campaign,  List<ConsentRow> consents)  $default,) {final _that = this;
switch (_that) {
case _CampaignDetail():
return $default(_that.campaign,_that.consents);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PriceChangeCampaignItem campaign,  List<ConsentRow> consents)?  $default,) {final _that = this;
switch (_that) {
case _CampaignDetail() when $default != null:
return $default(_that.campaign,_that.consents);case _:
  return null;

}
}

}

/// @nodoc


class _CampaignDetail implements CampaignDetail {
  const _CampaignDetail({required this.campaign, final  List<ConsentRow> consents = const <ConsentRow>[]}): _consents = consents;
  

@override final  PriceChangeCampaignItem campaign;
 final  List<ConsentRow> _consents;
@override@JsonKey() List<ConsentRow> get consents {
  if (_consents is EqualUnmodifiableListView) return _consents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_consents);
}


/// Create a copy of CampaignDetail
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CampaignDetailCopyWith<_CampaignDetail> get copyWith => __$CampaignDetailCopyWithImpl<_CampaignDetail>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CampaignDetail&&(identical(other.campaign, campaign) || other.campaign == campaign)&&const DeepCollectionEquality().equals(other._consents, _consents));
}


@override
int get hashCode => Object.hash(runtimeType,campaign,const DeepCollectionEquality().hash(_consents));

@override
String toString() {
  return 'CampaignDetail(campaign: $campaign, consents: $consents)';
}


}

/// @nodoc
abstract mixin class _$CampaignDetailCopyWith<$Res> implements $CampaignDetailCopyWith<$Res> {
  factory _$CampaignDetailCopyWith(_CampaignDetail value, $Res Function(_CampaignDetail) _then) = __$CampaignDetailCopyWithImpl;
@override @useResult
$Res call({
 PriceChangeCampaignItem campaign, List<ConsentRow> consents
});


@override $PriceChangeCampaignItemCopyWith<$Res> get campaign;

}
/// @nodoc
class __$CampaignDetailCopyWithImpl<$Res>
    implements _$CampaignDetailCopyWith<$Res> {
  __$CampaignDetailCopyWithImpl(this._self, this._then);

  final _CampaignDetail _self;
  final $Res Function(_CampaignDetail) _then;

/// Create a copy of CampaignDetail
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? campaign = null,Object? consents = null,}) {
  return _then(_CampaignDetail(
campaign: null == campaign ? _self.campaign : campaign // ignore: cast_nullable_to_non_nullable
as PriceChangeCampaignItem,consents: null == consents ? _self._consents : consents // ignore: cast_nullable_to_non_nullable
as List<ConsentRow>,
  ));
}

/// Create a copy of CampaignDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PriceChangeCampaignItemCopyWith<$Res> get campaign {
  
  return $PriceChangeCampaignItemCopyWith<$Res>(_self.campaign, (value) {
    return _then(_self.copyWith(campaign: value));
  });
}
}

/// @nodoc
mixin _$MyPriceChange {

 String get id; String get title; String get description; DateTime? get effectiveDate; List<String> get supportItemNumbers; String get status; ConsentRow? get myConsent;
/// Create a copy of MyPriceChange
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MyPriceChangeCopyWith<MyPriceChange> get copyWith => _$MyPriceChangeCopyWithImpl<MyPriceChange>(this as MyPriceChange, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MyPriceChange&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.effectiveDate, effectiveDate) || other.effectiveDate == effectiveDate)&&const DeepCollectionEquality().equals(other.supportItemNumbers, supportItemNumbers)&&(identical(other.status, status) || other.status == status)&&(identical(other.myConsent, myConsent) || other.myConsent == myConsent));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,description,effectiveDate,const DeepCollectionEquality().hash(supportItemNumbers),status,myConsent);

@override
String toString() {
  return 'MyPriceChange(id: $id, title: $title, description: $description, effectiveDate: $effectiveDate, supportItemNumbers: $supportItemNumbers, status: $status, myConsent: $myConsent)';
}


}

/// @nodoc
abstract mixin class $MyPriceChangeCopyWith<$Res>  {
  factory $MyPriceChangeCopyWith(MyPriceChange value, $Res Function(MyPriceChange) _then) = _$MyPriceChangeCopyWithImpl;
@useResult
$Res call({
 String id, String title, String description, DateTime? effectiveDate, List<String> supportItemNumbers, String status, ConsentRow? myConsent
});


$ConsentRowCopyWith<$Res>? get myConsent;

}
/// @nodoc
class _$MyPriceChangeCopyWithImpl<$Res>
    implements $MyPriceChangeCopyWith<$Res> {
  _$MyPriceChangeCopyWithImpl(this._self, this._then);

  final MyPriceChange _self;
  final $Res Function(MyPriceChange) _then;

/// Create a copy of MyPriceChange
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? description = null,Object? effectiveDate = freezed,Object? supportItemNumbers = null,Object? status = null,Object? myConsent = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,effectiveDate: freezed == effectiveDate ? _self.effectiveDate : effectiveDate // ignore: cast_nullable_to_non_nullable
as DateTime?,supportItemNumbers: null == supportItemNumbers ? _self.supportItemNumbers : supportItemNumbers // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,myConsent: freezed == myConsent ? _self.myConsent : myConsent // ignore: cast_nullable_to_non_nullable
as ConsentRow?,
  ));
}
/// Create a copy of MyPriceChange
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentRowCopyWith<$Res>? get myConsent {
    if (_self.myConsent == null) {
    return null;
  }

  return $ConsentRowCopyWith<$Res>(_self.myConsent!, (value) {
    return _then(_self.copyWith(myConsent: value));
  });
}
}


/// Adds pattern-matching-related methods to [MyPriceChange].
extension MyPriceChangePatterns on MyPriceChange {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MyPriceChange value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MyPriceChange() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MyPriceChange value)  $default,){
final _that = this;
switch (_that) {
case _MyPriceChange():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MyPriceChange value)?  $default,){
final _that = this;
switch (_that) {
case _MyPriceChange() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String description,  DateTime? effectiveDate,  List<String> supportItemNumbers,  String status,  ConsentRow? myConsent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MyPriceChange() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.effectiveDate,_that.supportItemNumbers,_that.status,_that.myConsent);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String description,  DateTime? effectiveDate,  List<String> supportItemNumbers,  String status,  ConsentRow? myConsent)  $default,) {final _that = this;
switch (_that) {
case _MyPriceChange():
return $default(_that.id,_that.title,_that.description,_that.effectiveDate,_that.supportItemNumbers,_that.status,_that.myConsent);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String description,  DateTime? effectiveDate,  List<String> supportItemNumbers,  String status,  ConsentRow? myConsent)?  $default,) {final _that = this;
switch (_that) {
case _MyPriceChange() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.effectiveDate,_that.supportItemNumbers,_that.status,_that.myConsent);case _:
  return null;

}
}

}

/// @nodoc


class _MyPriceChange extends MyPriceChange {
  const _MyPriceChange({required this.id, required this.title, required this.description, this.effectiveDate, final  List<String> supportItemNumbers = const <String>[], this.status = 'sent', this.myConsent}): _supportItemNumbers = supportItemNumbers,super._();
  

@override final  String id;
@override final  String title;
@override final  String description;
@override final  DateTime? effectiveDate;
 final  List<String> _supportItemNumbers;
@override@JsonKey() List<String> get supportItemNumbers {
  if (_supportItemNumbers is EqualUnmodifiableListView) return _supportItemNumbers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_supportItemNumbers);
}

@override@JsonKey() final  String status;
@override final  ConsentRow? myConsent;

/// Create a copy of MyPriceChange
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MyPriceChangeCopyWith<_MyPriceChange> get copyWith => __$MyPriceChangeCopyWithImpl<_MyPriceChange>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MyPriceChange&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.effectiveDate, effectiveDate) || other.effectiveDate == effectiveDate)&&const DeepCollectionEquality().equals(other._supportItemNumbers, _supportItemNumbers)&&(identical(other.status, status) || other.status == status)&&(identical(other.myConsent, myConsent) || other.myConsent == myConsent));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,description,effectiveDate,const DeepCollectionEquality().hash(_supportItemNumbers),status,myConsent);

@override
String toString() {
  return 'MyPriceChange(id: $id, title: $title, description: $description, effectiveDate: $effectiveDate, supportItemNumbers: $supportItemNumbers, status: $status, myConsent: $myConsent)';
}


}

/// @nodoc
abstract mixin class _$MyPriceChangeCopyWith<$Res> implements $MyPriceChangeCopyWith<$Res> {
  factory _$MyPriceChangeCopyWith(_MyPriceChange value, $Res Function(_MyPriceChange) _then) = __$MyPriceChangeCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String description, DateTime? effectiveDate, List<String> supportItemNumbers, String status, ConsentRow? myConsent
});


@override $ConsentRowCopyWith<$Res>? get myConsent;

}
/// @nodoc
class __$MyPriceChangeCopyWithImpl<$Res>
    implements _$MyPriceChangeCopyWith<$Res> {
  __$MyPriceChangeCopyWithImpl(this._self, this._then);

  final _MyPriceChange _self;
  final $Res Function(_MyPriceChange) _then;

/// Create a copy of MyPriceChange
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? description = null,Object? effectiveDate = freezed,Object? supportItemNumbers = null,Object? status = null,Object? myConsent = freezed,}) {
  return _then(_MyPriceChange(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,effectiveDate: freezed == effectiveDate ? _self.effectiveDate : effectiveDate // ignore: cast_nullable_to_non_nullable
as DateTime?,supportItemNumbers: null == supportItemNumbers ? _self._supportItemNumbers : supportItemNumbers // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,myConsent: freezed == myConsent ? _self.myConsent : myConsent // ignore: cast_nullable_to_non_nullable
as ConsentRow?,
  ));
}

/// Create a copy of MyPriceChange
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ConsentRowCopyWith<$Res>? get myConsent {
    if (_self.myConsent == null) {
    return null;
  }

  return $ConsentRowCopyWith<$Res>(_self.myConsent!, (value) {
    return _then(_self.copyWith(myConsent: value));
  });
}
}

/// @nodoc
mixin _$PriceConsentState {

 List<PriceChangeCampaignItem> get campaigns; bool get isLoading; bool get isMutating; String? get error; CampaignDetail? get detail; bool get detailLoading;
/// Create a copy of PriceConsentState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PriceConsentStateCopyWith<PriceConsentState> get copyWith => _$PriceConsentStateCopyWithImpl<PriceConsentState>(this as PriceConsentState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PriceConsentState&&const DeepCollectionEquality().equals(other.campaigns, campaigns)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isMutating, isMutating) || other.isMutating == isMutating)&&(identical(other.error, error) || other.error == error)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.detailLoading, detailLoading) || other.detailLoading == detailLoading));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(campaigns),isLoading,isMutating,error,detail,detailLoading);

@override
String toString() {
  return 'PriceConsentState(campaigns: $campaigns, isLoading: $isLoading, isMutating: $isMutating, error: $error, detail: $detail, detailLoading: $detailLoading)';
}


}

/// @nodoc
abstract mixin class $PriceConsentStateCopyWith<$Res>  {
  factory $PriceConsentStateCopyWith(PriceConsentState value, $Res Function(PriceConsentState) _then) = _$PriceConsentStateCopyWithImpl;
@useResult
$Res call({
 List<PriceChangeCampaignItem> campaigns, bool isLoading, bool isMutating, String? error, CampaignDetail? detail, bool detailLoading
});


$CampaignDetailCopyWith<$Res>? get detail;

}
/// @nodoc
class _$PriceConsentStateCopyWithImpl<$Res>
    implements $PriceConsentStateCopyWith<$Res> {
  _$PriceConsentStateCopyWithImpl(this._self, this._then);

  final PriceConsentState _self;
  final $Res Function(PriceConsentState) _then;

/// Create a copy of PriceConsentState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? campaigns = null,Object? isLoading = null,Object? isMutating = null,Object? error = freezed,Object? detail = freezed,Object? detailLoading = null,}) {
  return _then(_self.copyWith(
campaigns: null == campaigns ? _self.campaigns : campaigns // ignore: cast_nullable_to_non_nullable
as List<PriceChangeCampaignItem>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isMutating: null == isMutating ? _self.isMutating : isMutating // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as CampaignDetail?,detailLoading: null == detailLoading ? _self.detailLoading : detailLoading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of PriceConsentState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CampaignDetailCopyWith<$Res>? get detail {
    if (_self.detail == null) {
    return null;
  }

  return $CampaignDetailCopyWith<$Res>(_self.detail!, (value) {
    return _then(_self.copyWith(detail: value));
  });
}
}


/// Adds pattern-matching-related methods to [PriceConsentState].
extension PriceConsentStatePatterns on PriceConsentState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PriceConsentState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PriceConsentState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PriceConsentState value)  $default,){
final _that = this;
switch (_that) {
case _PriceConsentState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PriceConsentState value)?  $default,){
final _that = this;
switch (_that) {
case _PriceConsentState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<PriceChangeCampaignItem> campaigns,  bool isLoading,  bool isMutating,  String? error,  CampaignDetail? detail,  bool detailLoading)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PriceConsentState() when $default != null:
return $default(_that.campaigns,_that.isLoading,_that.isMutating,_that.error,_that.detail,_that.detailLoading);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<PriceChangeCampaignItem> campaigns,  bool isLoading,  bool isMutating,  String? error,  CampaignDetail? detail,  bool detailLoading)  $default,) {final _that = this;
switch (_that) {
case _PriceConsentState():
return $default(_that.campaigns,_that.isLoading,_that.isMutating,_that.error,_that.detail,_that.detailLoading);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<PriceChangeCampaignItem> campaigns,  bool isLoading,  bool isMutating,  String? error,  CampaignDetail? detail,  bool detailLoading)?  $default,) {final _that = this;
switch (_that) {
case _PriceConsentState() when $default != null:
return $default(_that.campaigns,_that.isLoading,_that.isMutating,_that.error,_that.detail,_that.detailLoading);case _:
  return null;

}
}

}

/// @nodoc


class _PriceConsentState implements PriceConsentState {
  const _PriceConsentState({final  List<PriceChangeCampaignItem> campaigns = const <PriceChangeCampaignItem>[], this.isLoading = false, this.isMutating = false, this.error, this.detail, this.detailLoading = false}): _campaigns = campaigns;
  

 final  List<PriceChangeCampaignItem> _campaigns;
@override@JsonKey() List<PriceChangeCampaignItem> get campaigns {
  if (_campaigns is EqualUnmodifiableListView) return _campaigns;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_campaigns);
}

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  bool isMutating;
@override final  String? error;
@override final  CampaignDetail? detail;
@override@JsonKey() final  bool detailLoading;

/// Create a copy of PriceConsentState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PriceConsentStateCopyWith<_PriceConsentState> get copyWith => __$PriceConsentStateCopyWithImpl<_PriceConsentState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PriceConsentState&&const DeepCollectionEquality().equals(other._campaigns, _campaigns)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isMutating, isMutating) || other.isMutating == isMutating)&&(identical(other.error, error) || other.error == error)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.detailLoading, detailLoading) || other.detailLoading == detailLoading));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_campaigns),isLoading,isMutating,error,detail,detailLoading);

@override
String toString() {
  return 'PriceConsentState(campaigns: $campaigns, isLoading: $isLoading, isMutating: $isMutating, error: $error, detail: $detail, detailLoading: $detailLoading)';
}


}

/// @nodoc
abstract mixin class _$PriceConsentStateCopyWith<$Res> implements $PriceConsentStateCopyWith<$Res> {
  factory _$PriceConsentStateCopyWith(_PriceConsentState value, $Res Function(_PriceConsentState) _then) = __$PriceConsentStateCopyWithImpl;
@override @useResult
$Res call({
 List<PriceChangeCampaignItem> campaigns, bool isLoading, bool isMutating, String? error, CampaignDetail? detail, bool detailLoading
});


@override $CampaignDetailCopyWith<$Res>? get detail;

}
/// @nodoc
class __$PriceConsentStateCopyWithImpl<$Res>
    implements _$PriceConsentStateCopyWith<$Res> {
  __$PriceConsentStateCopyWithImpl(this._self, this._then);

  final _PriceConsentState _self;
  final $Res Function(_PriceConsentState) _then;

/// Create a copy of PriceConsentState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? campaigns = null,Object? isLoading = null,Object? isMutating = null,Object? error = freezed,Object? detail = freezed,Object? detailLoading = null,}) {
  return _then(_PriceConsentState(
campaigns: null == campaigns ? _self._campaigns : campaigns // ignore: cast_nullable_to_non_nullable
as List<PriceChangeCampaignItem>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isMutating: null == isMutating ? _self.isMutating : isMutating // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as CampaignDetail?,detailLoading: null == detailLoading ? _self.detailLoading : detailLoading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of PriceConsentState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CampaignDetailCopyWith<$Res>? get detail {
    if (_self.detail == null) {
    return null;
  }

  return $CampaignDetailCopyWith<$Res>(_self.detail!, (value) {
    return _then(_self.copyWith(detail: value));
  });
}
}

/// @nodoc
mixin _$ClientPriceConsentState {

 List<MyPriceChange> get myChanges; bool get isLoading; bool get isMutating; String? get error;
/// Create a copy of ClientPriceConsentState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClientPriceConsentStateCopyWith<ClientPriceConsentState> get copyWith => _$ClientPriceConsentStateCopyWithImpl<ClientPriceConsentState>(this as ClientPriceConsentState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClientPriceConsentState&&const DeepCollectionEquality().equals(other.myChanges, myChanges)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isMutating, isMutating) || other.isMutating == isMutating)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(myChanges),isLoading,isMutating,error);

@override
String toString() {
  return 'ClientPriceConsentState(myChanges: $myChanges, isLoading: $isLoading, isMutating: $isMutating, error: $error)';
}


}

/// @nodoc
abstract mixin class $ClientPriceConsentStateCopyWith<$Res>  {
  factory $ClientPriceConsentStateCopyWith(ClientPriceConsentState value, $Res Function(ClientPriceConsentState) _then) = _$ClientPriceConsentStateCopyWithImpl;
@useResult
$Res call({
 List<MyPriceChange> myChanges, bool isLoading, bool isMutating, String? error
});




}
/// @nodoc
class _$ClientPriceConsentStateCopyWithImpl<$Res>
    implements $ClientPriceConsentStateCopyWith<$Res> {
  _$ClientPriceConsentStateCopyWithImpl(this._self, this._then);

  final ClientPriceConsentState _self;
  final $Res Function(ClientPriceConsentState) _then;

/// Create a copy of ClientPriceConsentState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? myChanges = null,Object? isLoading = null,Object? isMutating = null,Object? error = freezed,}) {
  return _then(_self.copyWith(
myChanges: null == myChanges ? _self.myChanges : myChanges // ignore: cast_nullable_to_non_nullable
as List<MyPriceChange>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isMutating: null == isMutating ? _self.isMutating : isMutating // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ClientPriceConsentState].
extension ClientPriceConsentStatePatterns on ClientPriceConsentState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClientPriceConsentState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClientPriceConsentState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClientPriceConsentState value)  $default,){
final _that = this;
switch (_that) {
case _ClientPriceConsentState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClientPriceConsentState value)?  $default,){
final _that = this;
switch (_that) {
case _ClientPriceConsentState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<MyPriceChange> myChanges,  bool isLoading,  bool isMutating,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClientPriceConsentState() when $default != null:
return $default(_that.myChanges,_that.isLoading,_that.isMutating,_that.error);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<MyPriceChange> myChanges,  bool isLoading,  bool isMutating,  String? error)  $default,) {final _that = this;
switch (_that) {
case _ClientPriceConsentState():
return $default(_that.myChanges,_that.isLoading,_that.isMutating,_that.error);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<MyPriceChange> myChanges,  bool isLoading,  bool isMutating,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _ClientPriceConsentState() when $default != null:
return $default(_that.myChanges,_that.isLoading,_that.isMutating,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _ClientPriceConsentState implements ClientPriceConsentState {
  const _ClientPriceConsentState({final  List<MyPriceChange> myChanges = const <MyPriceChange>[], this.isLoading = false, this.isMutating = false, this.error}): _myChanges = myChanges;
  

 final  List<MyPriceChange> _myChanges;
@override@JsonKey() List<MyPriceChange> get myChanges {
  if (_myChanges is EqualUnmodifiableListView) return _myChanges;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_myChanges);
}

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  bool isMutating;
@override final  String? error;

/// Create a copy of ClientPriceConsentState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClientPriceConsentStateCopyWith<_ClientPriceConsentState> get copyWith => __$ClientPriceConsentStateCopyWithImpl<_ClientPriceConsentState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClientPriceConsentState&&const DeepCollectionEquality().equals(other._myChanges, _myChanges)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isMutating, isMutating) || other.isMutating == isMutating)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_myChanges),isLoading,isMutating,error);

@override
String toString() {
  return 'ClientPriceConsentState(myChanges: $myChanges, isLoading: $isLoading, isMutating: $isMutating, error: $error)';
}


}

/// @nodoc
abstract mixin class _$ClientPriceConsentStateCopyWith<$Res> implements $ClientPriceConsentStateCopyWith<$Res> {
  factory _$ClientPriceConsentStateCopyWith(_ClientPriceConsentState value, $Res Function(_ClientPriceConsentState) _then) = __$ClientPriceConsentStateCopyWithImpl;
@override @useResult
$Res call({
 List<MyPriceChange> myChanges, bool isLoading, bool isMutating, String? error
});




}
/// @nodoc
class __$ClientPriceConsentStateCopyWithImpl<$Res>
    implements _$ClientPriceConsentStateCopyWith<$Res> {
  __$ClientPriceConsentStateCopyWithImpl(this._self, this._then);

  final _ClientPriceConsentState _self;
  final $Res Function(_ClientPriceConsentState) _then;

/// Create a copy of ClientPriceConsentState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? myChanges = null,Object? isLoading = null,Object? isMutating = null,Object? error = freezed,}) {
  return _then(_ClientPriceConsentState(
myChanges: null == myChanges ? _self._myChanges : myChanges // ignore: cast_nullable_to_non_nullable
as List<MyPriceChange>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isMutating: null == isMutating ? _self.isMutating : isMutating // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
