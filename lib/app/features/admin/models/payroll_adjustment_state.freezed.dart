// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'payroll_adjustment_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PayrollActor {

 String? get userId; String? get email; String? get name;
/// Create a copy of PayrollActor
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayrollActorCopyWith<PayrollActor> get copyWith => _$PayrollActorCopyWithImpl<PayrollActor>(this as PayrollActor, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayrollActor&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.email, email) || other.email == email)&&(identical(other.name, name) || other.name == name));
}


@override
int get hashCode => Object.hash(runtimeType,userId,email,name);

@override
String toString() {
  return 'PayrollActor(userId: $userId, email: $email, name: $name)';
}


}

/// @nodoc
abstract mixin class $PayrollActorCopyWith<$Res>  {
  factory $PayrollActorCopyWith(PayrollActor value, $Res Function(PayrollActor) _then) = _$PayrollActorCopyWithImpl;
@useResult
$Res call({
 String? userId, String? email, String? name
});




}
/// @nodoc
class _$PayrollActorCopyWithImpl<$Res>
    implements $PayrollActorCopyWith<$Res> {
  _$PayrollActorCopyWithImpl(this._self, this._then);

  final PayrollActor _self;
  final $Res Function(PayrollActor) _then;

/// Create a copy of PayrollActor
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


/// Adds pattern-matching-related methods to [PayrollActor].
extension PayrollActorPatterns on PayrollActor {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayrollActor value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayrollActor() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayrollActor value)  $default,){
final _that = this;
switch (_that) {
case _PayrollActor():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayrollActor value)?  $default,){
final _that = this;
switch (_that) {
case _PayrollActor() when $default != null:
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
case _PayrollActor() when $default != null:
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
case _PayrollActor():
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
case _PayrollActor() when $default != null:
return $default(_that.userId,_that.email,_that.name);case _:
  return null;

}
}

}

/// @nodoc


class _PayrollActor implements PayrollActor {
  const _PayrollActor({this.userId, this.email, this.name});
  

@override final  String? userId;
@override final  String? email;
@override final  String? name;

/// Create a copy of PayrollActor
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayrollActorCopyWith<_PayrollActor> get copyWith => __$PayrollActorCopyWithImpl<_PayrollActor>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayrollActor&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.email, email) || other.email == email)&&(identical(other.name, name) || other.name == name));
}


@override
int get hashCode => Object.hash(runtimeType,userId,email,name);

@override
String toString() {
  return 'PayrollActor(userId: $userId, email: $email, name: $name)';
}


}

/// @nodoc
abstract mixin class _$PayrollActorCopyWith<$Res> implements $PayrollActorCopyWith<$Res> {
  factory _$PayrollActorCopyWith(_PayrollActor value, $Res Function(_PayrollActor) _then) = __$PayrollActorCopyWithImpl;
@override @useResult
$Res call({
 String? userId, String? email, String? name
});




}
/// @nodoc
class __$PayrollActorCopyWithImpl<$Res>
    implements _$PayrollActorCopyWith<$Res> {
  __$PayrollActorCopyWithImpl(this._self, this._then);

  final _PayrollActor _self;
  final $Res Function(_PayrollActor) _then;

/// Create a copy of PayrollActor
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = freezed,Object? email = freezed,Object? name = freezed,}) {
  return _then(_PayrollActor(
userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$PayrollAffectedEntry {

 String get employeeId; String? get employeeName; String? get employeeEmail; String? get payPoint; String get status; String? get skipReason; double? get beforePayRate; double? get afterPayRate; double? get newBaseRate; String? get overrideEffectiveFrom;
/// Create a copy of PayrollAffectedEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayrollAffectedEntryCopyWith<PayrollAffectedEntry> get copyWith => _$PayrollAffectedEntryCopyWithImpl<PayrollAffectedEntry>(this as PayrollAffectedEntry, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayrollAffectedEntry&&(identical(other.employeeId, employeeId) || other.employeeId == employeeId)&&(identical(other.employeeName, employeeName) || other.employeeName == employeeName)&&(identical(other.employeeEmail, employeeEmail) || other.employeeEmail == employeeEmail)&&(identical(other.payPoint, payPoint) || other.payPoint == payPoint)&&(identical(other.status, status) || other.status == status)&&(identical(other.skipReason, skipReason) || other.skipReason == skipReason)&&(identical(other.beforePayRate, beforePayRate) || other.beforePayRate == beforePayRate)&&(identical(other.afterPayRate, afterPayRate) || other.afterPayRate == afterPayRate)&&(identical(other.newBaseRate, newBaseRate) || other.newBaseRate == newBaseRate)&&(identical(other.overrideEffectiveFrom, overrideEffectiveFrom) || other.overrideEffectiveFrom == overrideEffectiveFrom));
}


@override
int get hashCode => Object.hash(runtimeType,employeeId,employeeName,employeeEmail,payPoint,status,skipReason,beforePayRate,afterPayRate,newBaseRate,overrideEffectiveFrom);

@override
String toString() {
  return 'PayrollAffectedEntry(employeeId: $employeeId, employeeName: $employeeName, employeeEmail: $employeeEmail, payPoint: $payPoint, status: $status, skipReason: $skipReason, beforePayRate: $beforePayRate, afterPayRate: $afterPayRate, newBaseRate: $newBaseRate, overrideEffectiveFrom: $overrideEffectiveFrom)';
}


}

/// @nodoc
abstract mixin class $PayrollAffectedEntryCopyWith<$Res>  {
  factory $PayrollAffectedEntryCopyWith(PayrollAffectedEntry value, $Res Function(PayrollAffectedEntry) _then) = _$PayrollAffectedEntryCopyWithImpl;
@useResult
$Res call({
 String employeeId, String? employeeName, String? employeeEmail, String? payPoint, String status, String? skipReason, double? beforePayRate, double? afterPayRate, double? newBaseRate, String? overrideEffectiveFrom
});




}
/// @nodoc
class _$PayrollAffectedEntryCopyWithImpl<$Res>
    implements $PayrollAffectedEntryCopyWith<$Res> {
  _$PayrollAffectedEntryCopyWithImpl(this._self, this._then);

  final PayrollAffectedEntry _self;
  final $Res Function(PayrollAffectedEntry) _then;

/// Create a copy of PayrollAffectedEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? employeeId = null,Object? employeeName = freezed,Object? employeeEmail = freezed,Object? payPoint = freezed,Object? status = null,Object? skipReason = freezed,Object? beforePayRate = freezed,Object? afterPayRate = freezed,Object? newBaseRate = freezed,Object? overrideEffectiveFrom = freezed,}) {
  return _then(_self.copyWith(
employeeId: null == employeeId ? _self.employeeId : employeeId // ignore: cast_nullable_to_non_nullable
as String,employeeName: freezed == employeeName ? _self.employeeName : employeeName // ignore: cast_nullable_to_non_nullable
as String?,employeeEmail: freezed == employeeEmail ? _self.employeeEmail : employeeEmail // ignore: cast_nullable_to_non_nullable
as String?,payPoint: freezed == payPoint ? _self.payPoint : payPoint // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,skipReason: freezed == skipReason ? _self.skipReason : skipReason // ignore: cast_nullable_to_non_nullable
as String?,beforePayRate: freezed == beforePayRate ? _self.beforePayRate : beforePayRate // ignore: cast_nullable_to_non_nullable
as double?,afterPayRate: freezed == afterPayRate ? _self.afterPayRate : afterPayRate // ignore: cast_nullable_to_non_nullable
as double?,newBaseRate: freezed == newBaseRate ? _self.newBaseRate : newBaseRate // ignore: cast_nullable_to_non_nullable
as double?,overrideEffectiveFrom: freezed == overrideEffectiveFrom ? _self.overrideEffectiveFrom : overrideEffectiveFrom // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PayrollAffectedEntry].
extension PayrollAffectedEntryPatterns on PayrollAffectedEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayrollAffectedEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayrollAffectedEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayrollAffectedEntry value)  $default,){
final _that = this;
switch (_that) {
case _PayrollAffectedEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayrollAffectedEntry value)?  $default,){
final _that = this;
switch (_that) {
case _PayrollAffectedEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String employeeId,  String? employeeName,  String? employeeEmail,  String? payPoint,  String status,  String? skipReason,  double? beforePayRate,  double? afterPayRate,  double? newBaseRate,  String? overrideEffectiveFrom)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PayrollAffectedEntry() when $default != null:
return $default(_that.employeeId,_that.employeeName,_that.employeeEmail,_that.payPoint,_that.status,_that.skipReason,_that.beforePayRate,_that.afterPayRate,_that.newBaseRate,_that.overrideEffectiveFrom);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String employeeId,  String? employeeName,  String? employeeEmail,  String? payPoint,  String status,  String? skipReason,  double? beforePayRate,  double? afterPayRate,  double? newBaseRate,  String? overrideEffectiveFrom)  $default,) {final _that = this;
switch (_that) {
case _PayrollAffectedEntry():
return $default(_that.employeeId,_that.employeeName,_that.employeeEmail,_that.payPoint,_that.status,_that.skipReason,_that.beforePayRate,_that.afterPayRate,_that.newBaseRate,_that.overrideEffectiveFrom);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String employeeId,  String? employeeName,  String? employeeEmail,  String? payPoint,  String status,  String? skipReason,  double? beforePayRate,  double? afterPayRate,  double? newBaseRate,  String? overrideEffectiveFrom)?  $default,) {final _that = this;
switch (_that) {
case _PayrollAffectedEntry() when $default != null:
return $default(_that.employeeId,_that.employeeName,_that.employeeEmail,_that.payPoint,_that.status,_that.skipReason,_that.beforePayRate,_that.afterPayRate,_that.newBaseRate,_that.overrideEffectiveFrom);case _:
  return null;

}
}

}

/// @nodoc


class _PayrollAffectedEntry implements PayrollAffectedEntry {
  const _PayrollAffectedEntry({required this.employeeId, this.employeeName, this.employeeEmail, this.payPoint, this.status = 'applied', this.skipReason, this.beforePayRate, this.afterPayRate, this.newBaseRate, this.overrideEffectiveFrom});
  

@override final  String employeeId;
@override final  String? employeeName;
@override final  String? employeeEmail;
@override final  String? payPoint;
@override@JsonKey() final  String status;
@override final  String? skipReason;
@override final  double? beforePayRate;
@override final  double? afterPayRate;
@override final  double? newBaseRate;
@override final  String? overrideEffectiveFrom;

/// Create a copy of PayrollAffectedEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayrollAffectedEntryCopyWith<_PayrollAffectedEntry> get copyWith => __$PayrollAffectedEntryCopyWithImpl<_PayrollAffectedEntry>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayrollAffectedEntry&&(identical(other.employeeId, employeeId) || other.employeeId == employeeId)&&(identical(other.employeeName, employeeName) || other.employeeName == employeeName)&&(identical(other.employeeEmail, employeeEmail) || other.employeeEmail == employeeEmail)&&(identical(other.payPoint, payPoint) || other.payPoint == payPoint)&&(identical(other.status, status) || other.status == status)&&(identical(other.skipReason, skipReason) || other.skipReason == skipReason)&&(identical(other.beforePayRate, beforePayRate) || other.beforePayRate == beforePayRate)&&(identical(other.afterPayRate, afterPayRate) || other.afterPayRate == afterPayRate)&&(identical(other.newBaseRate, newBaseRate) || other.newBaseRate == newBaseRate)&&(identical(other.overrideEffectiveFrom, overrideEffectiveFrom) || other.overrideEffectiveFrom == overrideEffectiveFrom));
}


@override
int get hashCode => Object.hash(runtimeType,employeeId,employeeName,employeeEmail,payPoint,status,skipReason,beforePayRate,afterPayRate,newBaseRate,overrideEffectiveFrom);

@override
String toString() {
  return 'PayrollAffectedEntry(employeeId: $employeeId, employeeName: $employeeName, employeeEmail: $employeeEmail, payPoint: $payPoint, status: $status, skipReason: $skipReason, beforePayRate: $beforePayRate, afterPayRate: $afterPayRate, newBaseRate: $newBaseRate, overrideEffectiveFrom: $overrideEffectiveFrom)';
}


}

/// @nodoc
abstract mixin class _$PayrollAffectedEntryCopyWith<$Res> implements $PayrollAffectedEntryCopyWith<$Res> {
  factory _$PayrollAffectedEntryCopyWith(_PayrollAffectedEntry value, $Res Function(_PayrollAffectedEntry) _then) = __$PayrollAffectedEntryCopyWithImpl;
@override @useResult
$Res call({
 String employeeId, String? employeeName, String? employeeEmail, String? payPoint, String status, String? skipReason, double? beforePayRate, double? afterPayRate, double? newBaseRate, String? overrideEffectiveFrom
});




}
/// @nodoc
class __$PayrollAffectedEntryCopyWithImpl<$Res>
    implements _$PayrollAffectedEntryCopyWith<$Res> {
  __$PayrollAffectedEntryCopyWithImpl(this._self, this._then);

  final _PayrollAffectedEntry _self;
  final $Res Function(_PayrollAffectedEntry) _then;

/// Create a copy of PayrollAffectedEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? employeeId = null,Object? employeeName = freezed,Object? employeeEmail = freezed,Object? payPoint = freezed,Object? status = null,Object? skipReason = freezed,Object? beforePayRate = freezed,Object? afterPayRate = freezed,Object? newBaseRate = freezed,Object? overrideEffectiveFrom = freezed,}) {
  return _then(_PayrollAffectedEntry(
employeeId: null == employeeId ? _self.employeeId : employeeId // ignore: cast_nullable_to_non_nullable
as String,employeeName: freezed == employeeName ? _self.employeeName : employeeName // ignore: cast_nullable_to_non_nullable
as String?,employeeEmail: freezed == employeeEmail ? _self.employeeEmail : employeeEmail // ignore: cast_nullable_to_non_nullable
as String?,payPoint: freezed == payPoint ? _self.payPoint : payPoint // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,skipReason: freezed == skipReason ? _self.skipReason : skipReason // ignore: cast_nullable_to_non_nullable
as String?,beforePayRate: freezed == beforePayRate ? _self.beforePayRate : beforePayRate // ignore: cast_nullable_to_non_nullable
as double?,afterPayRate: freezed == afterPayRate ? _self.afterPayRate : afterPayRate // ignore: cast_nullable_to_non_nullable
as double?,newBaseRate: freezed == newBaseRate ? _self.newBaseRate : newBaseRate // ignore: cast_nullable_to_non_nullable
as double?,overrideEffectiveFrom: freezed == overrideEffectiveFrom ? _self.overrideEffectiveFrom : overrideEffectiveFrom // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$PayrollAdjustmentItem {

 String get id; String get name; double get percentRaise; DateTime? get effectiveDate; String get reason; String get source; String get status; String get scopeMode; List<String> get scopeEmployeeIds; List<String> get scopeLevels; List<PayrollAffectedEntry> get affected; PayrollActor? get createdBy; PayrollActor? get appliedBy; DateTime? get appliedAt; PayrollActor? get revertedBy; DateTime? get revertedAt; String? get revertReason; DateTime? get createdAt;
/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayrollAdjustmentItemCopyWith<PayrollAdjustmentItem> get copyWith => _$PayrollAdjustmentItemCopyWithImpl<PayrollAdjustmentItem>(this as PayrollAdjustmentItem, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayrollAdjustmentItem&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.percentRaise, percentRaise) || other.percentRaise == percentRaise)&&(identical(other.effectiveDate, effectiveDate) || other.effectiveDate == effectiveDate)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.source, source) || other.source == source)&&(identical(other.status, status) || other.status == status)&&(identical(other.scopeMode, scopeMode) || other.scopeMode == scopeMode)&&const DeepCollectionEquality().equals(other.scopeEmployeeIds, scopeEmployeeIds)&&const DeepCollectionEquality().equals(other.scopeLevels, scopeLevels)&&const DeepCollectionEquality().equals(other.affected, affected)&&(identical(other.createdBy, createdBy) || other.createdBy == createdBy)&&(identical(other.appliedBy, appliedBy) || other.appliedBy == appliedBy)&&(identical(other.appliedAt, appliedAt) || other.appliedAt == appliedAt)&&(identical(other.revertedBy, revertedBy) || other.revertedBy == revertedBy)&&(identical(other.revertedAt, revertedAt) || other.revertedAt == revertedAt)&&(identical(other.revertReason, revertReason) || other.revertReason == revertReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,percentRaise,effectiveDate,reason,source,status,scopeMode,const DeepCollectionEquality().hash(scopeEmployeeIds),const DeepCollectionEquality().hash(scopeLevels),const DeepCollectionEquality().hash(affected),createdBy,appliedBy,appliedAt,revertedBy,revertedAt,revertReason,createdAt);

@override
String toString() {
  return 'PayrollAdjustmentItem(id: $id, name: $name, percentRaise: $percentRaise, effectiveDate: $effectiveDate, reason: $reason, source: $source, status: $status, scopeMode: $scopeMode, scopeEmployeeIds: $scopeEmployeeIds, scopeLevels: $scopeLevels, affected: $affected, createdBy: $createdBy, appliedBy: $appliedBy, appliedAt: $appliedAt, revertedBy: $revertedBy, revertedAt: $revertedAt, revertReason: $revertReason, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $PayrollAdjustmentItemCopyWith<$Res>  {
  factory $PayrollAdjustmentItemCopyWith(PayrollAdjustmentItem value, $Res Function(PayrollAdjustmentItem) _then) = _$PayrollAdjustmentItemCopyWithImpl;
@useResult
$Res call({
 String id, String name, double percentRaise, DateTime? effectiveDate, String reason, String source, String status, String scopeMode, List<String> scopeEmployeeIds, List<String> scopeLevels, List<PayrollAffectedEntry> affected, PayrollActor? createdBy, PayrollActor? appliedBy, DateTime? appliedAt, PayrollActor? revertedBy, DateTime? revertedAt, String? revertReason, DateTime? createdAt
});


$PayrollActorCopyWith<$Res>? get createdBy;$PayrollActorCopyWith<$Res>? get appliedBy;$PayrollActorCopyWith<$Res>? get revertedBy;

}
/// @nodoc
class _$PayrollAdjustmentItemCopyWithImpl<$Res>
    implements $PayrollAdjustmentItemCopyWith<$Res> {
  _$PayrollAdjustmentItemCopyWithImpl(this._self, this._then);

  final PayrollAdjustmentItem _self;
  final $Res Function(PayrollAdjustmentItem) _then;

/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? percentRaise = null,Object? effectiveDate = freezed,Object? reason = null,Object? source = null,Object? status = null,Object? scopeMode = null,Object? scopeEmployeeIds = null,Object? scopeLevels = null,Object? affected = null,Object? createdBy = freezed,Object? appliedBy = freezed,Object? appliedAt = freezed,Object? revertedBy = freezed,Object? revertedAt = freezed,Object? revertReason = freezed,Object? createdAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,percentRaise: null == percentRaise ? _self.percentRaise : percentRaise // ignore: cast_nullable_to_non_nullable
as double,effectiveDate: freezed == effectiveDate ? _self.effectiveDate : effectiveDate // ignore: cast_nullable_to_non_nullable
as DateTime?,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,scopeMode: null == scopeMode ? _self.scopeMode : scopeMode // ignore: cast_nullable_to_non_nullable
as String,scopeEmployeeIds: null == scopeEmployeeIds ? _self.scopeEmployeeIds : scopeEmployeeIds // ignore: cast_nullable_to_non_nullable
as List<String>,scopeLevels: null == scopeLevels ? _self.scopeLevels : scopeLevels // ignore: cast_nullable_to_non_nullable
as List<String>,affected: null == affected ? _self.affected : affected // ignore: cast_nullable_to_non_nullable
as List<PayrollAffectedEntry>,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as PayrollActor?,appliedBy: freezed == appliedBy ? _self.appliedBy : appliedBy // ignore: cast_nullable_to_non_nullable
as PayrollActor?,appliedAt: freezed == appliedAt ? _self.appliedAt : appliedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revertedBy: freezed == revertedBy ? _self.revertedBy : revertedBy // ignore: cast_nullable_to_non_nullable
as PayrollActor?,revertedAt: freezed == revertedAt ? _self.revertedAt : revertedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revertReason: freezed == revertReason ? _self.revertReason : revertReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayrollActorCopyWith<$Res>? get createdBy {
    if (_self.createdBy == null) {
    return null;
  }

  return $PayrollActorCopyWith<$Res>(_self.createdBy!, (value) {
    return _then(_self.copyWith(createdBy: value));
  });
}/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayrollActorCopyWith<$Res>? get appliedBy {
    if (_self.appliedBy == null) {
    return null;
  }

  return $PayrollActorCopyWith<$Res>(_self.appliedBy!, (value) {
    return _then(_self.copyWith(appliedBy: value));
  });
}/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayrollActorCopyWith<$Res>? get revertedBy {
    if (_self.revertedBy == null) {
    return null;
  }

  return $PayrollActorCopyWith<$Res>(_self.revertedBy!, (value) {
    return _then(_self.copyWith(revertedBy: value));
  });
}
}


/// Adds pattern-matching-related methods to [PayrollAdjustmentItem].
extension PayrollAdjustmentItemPatterns on PayrollAdjustmentItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayrollAdjustmentItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayrollAdjustmentItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayrollAdjustmentItem value)  $default,){
final _that = this;
switch (_that) {
case _PayrollAdjustmentItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayrollAdjustmentItem value)?  $default,){
final _that = this;
switch (_that) {
case _PayrollAdjustmentItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  double percentRaise,  DateTime? effectiveDate,  String reason,  String source,  String status,  String scopeMode,  List<String> scopeEmployeeIds,  List<String> scopeLevels,  List<PayrollAffectedEntry> affected,  PayrollActor? createdBy,  PayrollActor? appliedBy,  DateTime? appliedAt,  PayrollActor? revertedBy,  DateTime? revertedAt,  String? revertReason,  DateTime? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PayrollAdjustmentItem() when $default != null:
return $default(_that.id,_that.name,_that.percentRaise,_that.effectiveDate,_that.reason,_that.source,_that.status,_that.scopeMode,_that.scopeEmployeeIds,_that.scopeLevels,_that.affected,_that.createdBy,_that.appliedBy,_that.appliedAt,_that.revertedBy,_that.revertedAt,_that.revertReason,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  double percentRaise,  DateTime? effectiveDate,  String reason,  String source,  String status,  String scopeMode,  List<String> scopeEmployeeIds,  List<String> scopeLevels,  List<PayrollAffectedEntry> affected,  PayrollActor? createdBy,  PayrollActor? appliedBy,  DateTime? appliedAt,  PayrollActor? revertedBy,  DateTime? revertedAt,  String? revertReason,  DateTime? createdAt)  $default,) {final _that = this;
switch (_that) {
case _PayrollAdjustmentItem():
return $default(_that.id,_that.name,_that.percentRaise,_that.effectiveDate,_that.reason,_that.source,_that.status,_that.scopeMode,_that.scopeEmployeeIds,_that.scopeLevels,_that.affected,_that.createdBy,_that.appliedBy,_that.appliedAt,_that.revertedBy,_that.revertedAt,_that.revertReason,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  double percentRaise,  DateTime? effectiveDate,  String reason,  String source,  String status,  String scopeMode,  List<String> scopeEmployeeIds,  List<String> scopeLevels,  List<PayrollAffectedEntry> affected,  PayrollActor? createdBy,  PayrollActor? appliedBy,  DateTime? appliedAt,  PayrollActor? revertedBy,  DateTime? revertedAt,  String? revertReason,  DateTime? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _PayrollAdjustmentItem() when $default != null:
return $default(_that.id,_that.name,_that.percentRaise,_that.effectiveDate,_that.reason,_that.source,_that.status,_that.scopeMode,_that.scopeEmployeeIds,_that.scopeLevels,_that.affected,_that.createdBy,_that.appliedBy,_that.appliedAt,_that.revertedBy,_that.revertedAt,_that.revertReason,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc


class _PayrollAdjustmentItem extends PayrollAdjustmentItem {
  const _PayrollAdjustmentItem({required this.id, required this.name, required this.percentRaise, this.effectiveDate, required this.reason, this.source = 'business_decision', this.status = 'draft', this.scopeMode = 'all', final  List<String> scopeEmployeeIds = const <String>[], final  List<String> scopeLevels = const <String>[], final  List<PayrollAffectedEntry> affected = const <PayrollAffectedEntry>[], this.createdBy, this.appliedBy, this.appliedAt, this.revertedBy, this.revertedAt, this.revertReason, this.createdAt}): _scopeEmployeeIds = scopeEmployeeIds,_scopeLevels = scopeLevels,_affected = affected,super._();
  

@override final  String id;
@override final  String name;
@override final  double percentRaise;
@override final  DateTime? effectiveDate;
@override final  String reason;
@override@JsonKey() final  String source;
@override@JsonKey() final  String status;
@override@JsonKey() final  String scopeMode;
 final  List<String> _scopeEmployeeIds;
@override@JsonKey() List<String> get scopeEmployeeIds {
  if (_scopeEmployeeIds is EqualUnmodifiableListView) return _scopeEmployeeIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_scopeEmployeeIds);
}

 final  List<String> _scopeLevels;
@override@JsonKey() List<String> get scopeLevels {
  if (_scopeLevels is EqualUnmodifiableListView) return _scopeLevels;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_scopeLevels);
}

 final  List<PayrollAffectedEntry> _affected;
@override@JsonKey() List<PayrollAffectedEntry> get affected {
  if (_affected is EqualUnmodifiableListView) return _affected;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_affected);
}

@override final  PayrollActor? createdBy;
@override final  PayrollActor? appliedBy;
@override final  DateTime? appliedAt;
@override final  PayrollActor? revertedBy;
@override final  DateTime? revertedAt;
@override final  String? revertReason;
@override final  DateTime? createdAt;

/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayrollAdjustmentItemCopyWith<_PayrollAdjustmentItem> get copyWith => __$PayrollAdjustmentItemCopyWithImpl<_PayrollAdjustmentItem>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayrollAdjustmentItem&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.percentRaise, percentRaise) || other.percentRaise == percentRaise)&&(identical(other.effectiveDate, effectiveDate) || other.effectiveDate == effectiveDate)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.source, source) || other.source == source)&&(identical(other.status, status) || other.status == status)&&(identical(other.scopeMode, scopeMode) || other.scopeMode == scopeMode)&&const DeepCollectionEquality().equals(other._scopeEmployeeIds, _scopeEmployeeIds)&&const DeepCollectionEquality().equals(other._scopeLevels, _scopeLevels)&&const DeepCollectionEquality().equals(other._affected, _affected)&&(identical(other.createdBy, createdBy) || other.createdBy == createdBy)&&(identical(other.appliedBy, appliedBy) || other.appliedBy == appliedBy)&&(identical(other.appliedAt, appliedAt) || other.appliedAt == appliedAt)&&(identical(other.revertedBy, revertedBy) || other.revertedBy == revertedBy)&&(identical(other.revertedAt, revertedAt) || other.revertedAt == revertedAt)&&(identical(other.revertReason, revertReason) || other.revertReason == revertReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,percentRaise,effectiveDate,reason,source,status,scopeMode,const DeepCollectionEquality().hash(_scopeEmployeeIds),const DeepCollectionEquality().hash(_scopeLevels),const DeepCollectionEquality().hash(_affected),createdBy,appliedBy,appliedAt,revertedBy,revertedAt,revertReason,createdAt);

@override
String toString() {
  return 'PayrollAdjustmentItem(id: $id, name: $name, percentRaise: $percentRaise, effectiveDate: $effectiveDate, reason: $reason, source: $source, status: $status, scopeMode: $scopeMode, scopeEmployeeIds: $scopeEmployeeIds, scopeLevels: $scopeLevels, affected: $affected, createdBy: $createdBy, appliedBy: $appliedBy, appliedAt: $appliedAt, revertedBy: $revertedBy, revertedAt: $revertedAt, revertReason: $revertReason, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$PayrollAdjustmentItemCopyWith<$Res> implements $PayrollAdjustmentItemCopyWith<$Res> {
  factory _$PayrollAdjustmentItemCopyWith(_PayrollAdjustmentItem value, $Res Function(_PayrollAdjustmentItem) _then) = __$PayrollAdjustmentItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, double percentRaise, DateTime? effectiveDate, String reason, String source, String status, String scopeMode, List<String> scopeEmployeeIds, List<String> scopeLevels, List<PayrollAffectedEntry> affected, PayrollActor? createdBy, PayrollActor? appliedBy, DateTime? appliedAt, PayrollActor? revertedBy, DateTime? revertedAt, String? revertReason, DateTime? createdAt
});


@override $PayrollActorCopyWith<$Res>? get createdBy;@override $PayrollActorCopyWith<$Res>? get appliedBy;@override $PayrollActorCopyWith<$Res>? get revertedBy;

}
/// @nodoc
class __$PayrollAdjustmentItemCopyWithImpl<$Res>
    implements _$PayrollAdjustmentItemCopyWith<$Res> {
  __$PayrollAdjustmentItemCopyWithImpl(this._self, this._then);

  final _PayrollAdjustmentItem _self;
  final $Res Function(_PayrollAdjustmentItem) _then;

/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? percentRaise = null,Object? effectiveDate = freezed,Object? reason = null,Object? source = null,Object? status = null,Object? scopeMode = null,Object? scopeEmployeeIds = null,Object? scopeLevels = null,Object? affected = null,Object? createdBy = freezed,Object? appliedBy = freezed,Object? appliedAt = freezed,Object? revertedBy = freezed,Object? revertedAt = freezed,Object? revertReason = freezed,Object? createdAt = freezed,}) {
  return _then(_PayrollAdjustmentItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,percentRaise: null == percentRaise ? _self.percentRaise : percentRaise // ignore: cast_nullable_to_non_nullable
as double,effectiveDate: freezed == effectiveDate ? _self.effectiveDate : effectiveDate // ignore: cast_nullable_to_non_nullable
as DateTime?,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,scopeMode: null == scopeMode ? _self.scopeMode : scopeMode // ignore: cast_nullable_to_non_nullable
as String,scopeEmployeeIds: null == scopeEmployeeIds ? _self._scopeEmployeeIds : scopeEmployeeIds // ignore: cast_nullable_to_non_nullable
as List<String>,scopeLevels: null == scopeLevels ? _self._scopeLevels : scopeLevels // ignore: cast_nullable_to_non_nullable
as List<String>,affected: null == affected ? _self._affected : affected // ignore: cast_nullable_to_non_nullable
as List<PayrollAffectedEntry>,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as PayrollActor?,appliedBy: freezed == appliedBy ? _self.appliedBy : appliedBy // ignore: cast_nullable_to_non_nullable
as PayrollActor?,appliedAt: freezed == appliedAt ? _self.appliedAt : appliedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revertedBy: freezed == revertedBy ? _self.revertedBy : revertedBy // ignore: cast_nullable_to_non_nullable
as PayrollActor?,revertedAt: freezed == revertedAt ? _self.revertedAt : revertedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revertReason: freezed == revertReason ? _self.revertReason : revertReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayrollActorCopyWith<$Res>? get createdBy {
    if (_self.createdBy == null) {
    return null;
  }

  return $PayrollActorCopyWith<$Res>(_self.createdBy!, (value) {
    return _then(_self.copyWith(createdBy: value));
  });
}/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayrollActorCopyWith<$Res>? get appliedBy {
    if (_self.appliedBy == null) {
    return null;
  }

  return $PayrollActorCopyWith<$Res>(_self.appliedBy!, (value) {
    return _then(_self.copyWith(appliedBy: value));
  });
}/// Create a copy of PayrollAdjustmentItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayrollActorCopyWith<$Res>? get revertedBy {
    if (_self.revertedBy == null) {
    return null;
  }

  return $PayrollActorCopyWith<$Res>(_self.revertedBy!, (value) {
    return _then(_self.copyWith(revertedBy: value));
  });
}
}

/// @nodoc
mixin _$PayrollPreviewRow {

 String get employeeId; String? get employeeName; String? get employeeEmail; String? get payPoint; double? get currentBaseRate; double? get projectedBaseRate; bool get raisesLegacyRates;
/// Create a copy of PayrollPreviewRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayrollPreviewRowCopyWith<PayrollPreviewRow> get copyWith => _$PayrollPreviewRowCopyWithImpl<PayrollPreviewRow>(this as PayrollPreviewRow, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayrollPreviewRow&&(identical(other.employeeId, employeeId) || other.employeeId == employeeId)&&(identical(other.employeeName, employeeName) || other.employeeName == employeeName)&&(identical(other.employeeEmail, employeeEmail) || other.employeeEmail == employeeEmail)&&(identical(other.payPoint, payPoint) || other.payPoint == payPoint)&&(identical(other.currentBaseRate, currentBaseRate) || other.currentBaseRate == currentBaseRate)&&(identical(other.projectedBaseRate, projectedBaseRate) || other.projectedBaseRate == projectedBaseRate)&&(identical(other.raisesLegacyRates, raisesLegacyRates) || other.raisesLegacyRates == raisesLegacyRates));
}


@override
int get hashCode => Object.hash(runtimeType,employeeId,employeeName,employeeEmail,payPoint,currentBaseRate,projectedBaseRate,raisesLegacyRates);

@override
String toString() {
  return 'PayrollPreviewRow(employeeId: $employeeId, employeeName: $employeeName, employeeEmail: $employeeEmail, payPoint: $payPoint, currentBaseRate: $currentBaseRate, projectedBaseRate: $projectedBaseRate, raisesLegacyRates: $raisesLegacyRates)';
}


}

/// @nodoc
abstract mixin class $PayrollPreviewRowCopyWith<$Res>  {
  factory $PayrollPreviewRowCopyWith(PayrollPreviewRow value, $Res Function(PayrollPreviewRow) _then) = _$PayrollPreviewRowCopyWithImpl;
@useResult
$Res call({
 String employeeId, String? employeeName, String? employeeEmail, String? payPoint, double? currentBaseRate, double? projectedBaseRate, bool raisesLegacyRates
});




}
/// @nodoc
class _$PayrollPreviewRowCopyWithImpl<$Res>
    implements $PayrollPreviewRowCopyWith<$Res> {
  _$PayrollPreviewRowCopyWithImpl(this._self, this._then);

  final PayrollPreviewRow _self;
  final $Res Function(PayrollPreviewRow) _then;

/// Create a copy of PayrollPreviewRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? employeeId = null,Object? employeeName = freezed,Object? employeeEmail = freezed,Object? payPoint = freezed,Object? currentBaseRate = freezed,Object? projectedBaseRate = freezed,Object? raisesLegacyRates = null,}) {
  return _then(_self.copyWith(
employeeId: null == employeeId ? _self.employeeId : employeeId // ignore: cast_nullable_to_non_nullable
as String,employeeName: freezed == employeeName ? _self.employeeName : employeeName // ignore: cast_nullable_to_non_nullable
as String?,employeeEmail: freezed == employeeEmail ? _self.employeeEmail : employeeEmail // ignore: cast_nullable_to_non_nullable
as String?,payPoint: freezed == payPoint ? _self.payPoint : payPoint // ignore: cast_nullable_to_non_nullable
as String?,currentBaseRate: freezed == currentBaseRate ? _self.currentBaseRate : currentBaseRate // ignore: cast_nullable_to_non_nullable
as double?,projectedBaseRate: freezed == projectedBaseRate ? _self.projectedBaseRate : projectedBaseRate // ignore: cast_nullable_to_non_nullable
as double?,raisesLegacyRates: null == raisesLegacyRates ? _self.raisesLegacyRates : raisesLegacyRates // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PayrollPreviewRow].
extension PayrollPreviewRowPatterns on PayrollPreviewRow {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayrollPreviewRow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayrollPreviewRow() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayrollPreviewRow value)  $default,){
final _that = this;
switch (_that) {
case _PayrollPreviewRow():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayrollPreviewRow value)?  $default,){
final _that = this;
switch (_that) {
case _PayrollPreviewRow() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String employeeId,  String? employeeName,  String? employeeEmail,  String? payPoint,  double? currentBaseRate,  double? projectedBaseRate,  bool raisesLegacyRates)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PayrollPreviewRow() when $default != null:
return $default(_that.employeeId,_that.employeeName,_that.employeeEmail,_that.payPoint,_that.currentBaseRate,_that.projectedBaseRate,_that.raisesLegacyRates);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String employeeId,  String? employeeName,  String? employeeEmail,  String? payPoint,  double? currentBaseRate,  double? projectedBaseRate,  bool raisesLegacyRates)  $default,) {final _that = this;
switch (_that) {
case _PayrollPreviewRow():
return $default(_that.employeeId,_that.employeeName,_that.employeeEmail,_that.payPoint,_that.currentBaseRate,_that.projectedBaseRate,_that.raisesLegacyRates);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String employeeId,  String? employeeName,  String? employeeEmail,  String? payPoint,  double? currentBaseRate,  double? projectedBaseRate,  bool raisesLegacyRates)?  $default,) {final _that = this;
switch (_that) {
case _PayrollPreviewRow() when $default != null:
return $default(_that.employeeId,_that.employeeName,_that.employeeEmail,_that.payPoint,_that.currentBaseRate,_that.projectedBaseRate,_that.raisesLegacyRates);case _:
  return null;

}
}

}

/// @nodoc


class _PayrollPreviewRow implements PayrollPreviewRow {
  const _PayrollPreviewRow({required this.employeeId, this.employeeName, this.employeeEmail, this.payPoint, this.currentBaseRate, this.projectedBaseRate, this.raisesLegacyRates = false});
  

@override final  String employeeId;
@override final  String? employeeName;
@override final  String? employeeEmail;
@override final  String? payPoint;
@override final  double? currentBaseRate;
@override final  double? projectedBaseRate;
@override@JsonKey() final  bool raisesLegacyRates;

/// Create a copy of PayrollPreviewRow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayrollPreviewRowCopyWith<_PayrollPreviewRow> get copyWith => __$PayrollPreviewRowCopyWithImpl<_PayrollPreviewRow>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayrollPreviewRow&&(identical(other.employeeId, employeeId) || other.employeeId == employeeId)&&(identical(other.employeeName, employeeName) || other.employeeName == employeeName)&&(identical(other.employeeEmail, employeeEmail) || other.employeeEmail == employeeEmail)&&(identical(other.payPoint, payPoint) || other.payPoint == payPoint)&&(identical(other.currentBaseRate, currentBaseRate) || other.currentBaseRate == currentBaseRate)&&(identical(other.projectedBaseRate, projectedBaseRate) || other.projectedBaseRate == projectedBaseRate)&&(identical(other.raisesLegacyRates, raisesLegacyRates) || other.raisesLegacyRates == raisesLegacyRates));
}


@override
int get hashCode => Object.hash(runtimeType,employeeId,employeeName,employeeEmail,payPoint,currentBaseRate,projectedBaseRate,raisesLegacyRates);

@override
String toString() {
  return 'PayrollPreviewRow(employeeId: $employeeId, employeeName: $employeeName, employeeEmail: $employeeEmail, payPoint: $payPoint, currentBaseRate: $currentBaseRate, projectedBaseRate: $projectedBaseRate, raisesLegacyRates: $raisesLegacyRates)';
}


}

/// @nodoc
abstract mixin class _$PayrollPreviewRowCopyWith<$Res> implements $PayrollPreviewRowCopyWith<$Res> {
  factory _$PayrollPreviewRowCopyWith(_PayrollPreviewRow value, $Res Function(_PayrollPreviewRow) _then) = __$PayrollPreviewRowCopyWithImpl;
@override @useResult
$Res call({
 String employeeId, String? employeeName, String? employeeEmail, String? payPoint, double? currentBaseRate, double? projectedBaseRate, bool raisesLegacyRates
});




}
/// @nodoc
class __$PayrollPreviewRowCopyWithImpl<$Res>
    implements _$PayrollPreviewRowCopyWith<$Res> {
  __$PayrollPreviewRowCopyWithImpl(this._self, this._then);

  final _PayrollPreviewRow _self;
  final $Res Function(_PayrollPreviewRow) _then;

/// Create a copy of PayrollPreviewRow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? employeeId = null,Object? employeeName = freezed,Object? employeeEmail = freezed,Object? payPoint = freezed,Object? currentBaseRate = freezed,Object? projectedBaseRate = freezed,Object? raisesLegacyRates = null,}) {
  return _then(_PayrollPreviewRow(
employeeId: null == employeeId ? _self.employeeId : employeeId // ignore: cast_nullable_to_non_nullable
as String,employeeName: freezed == employeeName ? _self.employeeName : employeeName // ignore: cast_nullable_to_non_nullable
as String?,employeeEmail: freezed == employeeEmail ? _self.employeeEmail : employeeEmail // ignore: cast_nullable_to_non_nullable
as String?,payPoint: freezed == payPoint ? _self.payPoint : payPoint // ignore: cast_nullable_to_non_nullable
as String?,currentBaseRate: freezed == currentBaseRate ? _self.currentBaseRate : currentBaseRate // ignore: cast_nullable_to_non_nullable
as double?,projectedBaseRate: freezed == projectedBaseRate ? _self.projectedBaseRate : projectedBaseRate // ignore: cast_nullable_to_non_nullable
as double?,raisesLegacyRates: null == raisesLegacyRates ? _self.raisesLegacyRates : raisesLegacyRates // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$PayrollBenchmarkRow {

 String get employeeId; String? get employeeName; String? get payPoint; String? get dswLevel; String? get dswLabel; double? get modelStandardHourlyRate; double? get modelCostPerBillableHour; double? get currentBaseRate; double? get rateVsModelStandard; double? get headroom; double? get headroomPct; bool get belowCost; String? get referenceItemName; double? get referenceCap; String? get note;
/// Create a copy of PayrollBenchmarkRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayrollBenchmarkRowCopyWith<PayrollBenchmarkRow> get copyWith => _$PayrollBenchmarkRowCopyWithImpl<PayrollBenchmarkRow>(this as PayrollBenchmarkRow, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayrollBenchmarkRow&&(identical(other.employeeId, employeeId) || other.employeeId == employeeId)&&(identical(other.employeeName, employeeName) || other.employeeName == employeeName)&&(identical(other.payPoint, payPoint) || other.payPoint == payPoint)&&(identical(other.dswLevel, dswLevel) || other.dswLevel == dswLevel)&&(identical(other.dswLabel, dswLabel) || other.dswLabel == dswLabel)&&(identical(other.modelStandardHourlyRate, modelStandardHourlyRate) || other.modelStandardHourlyRate == modelStandardHourlyRate)&&(identical(other.modelCostPerBillableHour, modelCostPerBillableHour) || other.modelCostPerBillableHour == modelCostPerBillableHour)&&(identical(other.currentBaseRate, currentBaseRate) || other.currentBaseRate == currentBaseRate)&&(identical(other.rateVsModelStandard, rateVsModelStandard) || other.rateVsModelStandard == rateVsModelStandard)&&(identical(other.headroom, headroom) || other.headroom == headroom)&&(identical(other.headroomPct, headroomPct) || other.headroomPct == headroomPct)&&(identical(other.belowCost, belowCost) || other.belowCost == belowCost)&&(identical(other.referenceItemName, referenceItemName) || other.referenceItemName == referenceItemName)&&(identical(other.referenceCap, referenceCap) || other.referenceCap == referenceCap)&&(identical(other.note, note) || other.note == note));
}


@override
int get hashCode => Object.hash(runtimeType,employeeId,employeeName,payPoint,dswLevel,dswLabel,modelStandardHourlyRate,modelCostPerBillableHour,currentBaseRate,rateVsModelStandard,headroom,headroomPct,belowCost,referenceItemName,referenceCap,note);

@override
String toString() {
  return 'PayrollBenchmarkRow(employeeId: $employeeId, employeeName: $employeeName, payPoint: $payPoint, dswLevel: $dswLevel, dswLabel: $dswLabel, modelStandardHourlyRate: $modelStandardHourlyRate, modelCostPerBillableHour: $modelCostPerBillableHour, currentBaseRate: $currentBaseRate, rateVsModelStandard: $rateVsModelStandard, headroom: $headroom, headroomPct: $headroomPct, belowCost: $belowCost, referenceItemName: $referenceItemName, referenceCap: $referenceCap, note: $note)';
}


}

/// @nodoc
abstract mixin class $PayrollBenchmarkRowCopyWith<$Res>  {
  factory $PayrollBenchmarkRowCopyWith(PayrollBenchmarkRow value, $Res Function(PayrollBenchmarkRow) _then) = _$PayrollBenchmarkRowCopyWithImpl;
@useResult
$Res call({
 String employeeId, String? employeeName, String? payPoint, String? dswLevel, String? dswLabel, double? modelStandardHourlyRate, double? modelCostPerBillableHour, double? currentBaseRate, double? rateVsModelStandard, double? headroom, double? headroomPct, bool belowCost, String? referenceItemName, double? referenceCap, String? note
});




}
/// @nodoc
class _$PayrollBenchmarkRowCopyWithImpl<$Res>
    implements $PayrollBenchmarkRowCopyWith<$Res> {
  _$PayrollBenchmarkRowCopyWithImpl(this._self, this._then);

  final PayrollBenchmarkRow _self;
  final $Res Function(PayrollBenchmarkRow) _then;

/// Create a copy of PayrollBenchmarkRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? employeeId = null,Object? employeeName = freezed,Object? payPoint = freezed,Object? dswLevel = freezed,Object? dswLabel = freezed,Object? modelStandardHourlyRate = freezed,Object? modelCostPerBillableHour = freezed,Object? currentBaseRate = freezed,Object? rateVsModelStandard = freezed,Object? headroom = freezed,Object? headroomPct = freezed,Object? belowCost = null,Object? referenceItemName = freezed,Object? referenceCap = freezed,Object? note = freezed,}) {
  return _then(_self.copyWith(
employeeId: null == employeeId ? _self.employeeId : employeeId // ignore: cast_nullable_to_non_nullable
as String,employeeName: freezed == employeeName ? _self.employeeName : employeeName // ignore: cast_nullable_to_non_nullable
as String?,payPoint: freezed == payPoint ? _self.payPoint : payPoint // ignore: cast_nullable_to_non_nullable
as String?,dswLevel: freezed == dswLevel ? _self.dswLevel : dswLevel // ignore: cast_nullable_to_non_nullable
as String?,dswLabel: freezed == dswLabel ? _self.dswLabel : dswLabel // ignore: cast_nullable_to_non_nullable
as String?,modelStandardHourlyRate: freezed == modelStandardHourlyRate ? _self.modelStandardHourlyRate : modelStandardHourlyRate // ignore: cast_nullable_to_non_nullable
as double?,modelCostPerBillableHour: freezed == modelCostPerBillableHour ? _self.modelCostPerBillableHour : modelCostPerBillableHour // ignore: cast_nullable_to_non_nullable
as double?,currentBaseRate: freezed == currentBaseRate ? _self.currentBaseRate : currentBaseRate // ignore: cast_nullable_to_non_nullable
as double?,rateVsModelStandard: freezed == rateVsModelStandard ? _self.rateVsModelStandard : rateVsModelStandard // ignore: cast_nullable_to_non_nullable
as double?,headroom: freezed == headroom ? _self.headroom : headroom // ignore: cast_nullable_to_non_nullable
as double?,headroomPct: freezed == headroomPct ? _self.headroomPct : headroomPct // ignore: cast_nullable_to_non_nullable
as double?,belowCost: null == belowCost ? _self.belowCost : belowCost // ignore: cast_nullable_to_non_nullable
as bool,referenceItemName: freezed == referenceItemName ? _self.referenceItemName : referenceItemName // ignore: cast_nullable_to_non_nullable
as String?,referenceCap: freezed == referenceCap ? _self.referenceCap : referenceCap // ignore: cast_nullable_to_non_nullable
as double?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PayrollBenchmarkRow].
extension PayrollBenchmarkRowPatterns on PayrollBenchmarkRow {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayrollBenchmarkRow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayrollBenchmarkRow() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayrollBenchmarkRow value)  $default,){
final _that = this;
switch (_that) {
case _PayrollBenchmarkRow():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayrollBenchmarkRow value)?  $default,){
final _that = this;
switch (_that) {
case _PayrollBenchmarkRow() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String employeeId,  String? employeeName,  String? payPoint,  String? dswLevel,  String? dswLabel,  double? modelStandardHourlyRate,  double? modelCostPerBillableHour,  double? currentBaseRate,  double? rateVsModelStandard,  double? headroom,  double? headroomPct,  bool belowCost,  String? referenceItemName,  double? referenceCap,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PayrollBenchmarkRow() when $default != null:
return $default(_that.employeeId,_that.employeeName,_that.payPoint,_that.dswLevel,_that.dswLabel,_that.modelStandardHourlyRate,_that.modelCostPerBillableHour,_that.currentBaseRate,_that.rateVsModelStandard,_that.headroom,_that.headroomPct,_that.belowCost,_that.referenceItemName,_that.referenceCap,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String employeeId,  String? employeeName,  String? payPoint,  String? dswLevel,  String? dswLabel,  double? modelStandardHourlyRate,  double? modelCostPerBillableHour,  double? currentBaseRate,  double? rateVsModelStandard,  double? headroom,  double? headroomPct,  bool belowCost,  String? referenceItemName,  double? referenceCap,  String? note)  $default,) {final _that = this;
switch (_that) {
case _PayrollBenchmarkRow():
return $default(_that.employeeId,_that.employeeName,_that.payPoint,_that.dswLevel,_that.dswLabel,_that.modelStandardHourlyRate,_that.modelCostPerBillableHour,_that.currentBaseRate,_that.rateVsModelStandard,_that.headroom,_that.headroomPct,_that.belowCost,_that.referenceItemName,_that.referenceCap,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String employeeId,  String? employeeName,  String? payPoint,  String? dswLevel,  String? dswLabel,  double? modelStandardHourlyRate,  double? modelCostPerBillableHour,  double? currentBaseRate,  double? rateVsModelStandard,  double? headroom,  double? headroomPct,  bool belowCost,  String? referenceItemName,  double? referenceCap,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _PayrollBenchmarkRow() when $default != null:
return $default(_that.employeeId,_that.employeeName,_that.payPoint,_that.dswLevel,_that.dswLabel,_that.modelStandardHourlyRate,_that.modelCostPerBillableHour,_that.currentBaseRate,_that.rateVsModelStandard,_that.headroom,_that.headroomPct,_that.belowCost,_that.referenceItemName,_that.referenceCap,_that.note);case _:
  return null;

}
}

}

/// @nodoc


class _PayrollBenchmarkRow implements PayrollBenchmarkRow {
  const _PayrollBenchmarkRow({required this.employeeId, this.employeeName, this.payPoint, this.dswLevel, this.dswLabel, this.modelStandardHourlyRate, this.modelCostPerBillableHour, this.currentBaseRate, this.rateVsModelStandard, this.headroom, this.headroomPct, this.belowCost = false, this.referenceItemName, this.referenceCap, this.note});
  

@override final  String employeeId;
@override final  String? employeeName;
@override final  String? payPoint;
@override final  String? dswLevel;
@override final  String? dswLabel;
@override final  double? modelStandardHourlyRate;
@override final  double? modelCostPerBillableHour;
@override final  double? currentBaseRate;
@override final  double? rateVsModelStandard;
@override final  double? headroom;
@override final  double? headroomPct;
@override@JsonKey() final  bool belowCost;
@override final  String? referenceItemName;
@override final  double? referenceCap;
@override final  String? note;

/// Create a copy of PayrollBenchmarkRow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayrollBenchmarkRowCopyWith<_PayrollBenchmarkRow> get copyWith => __$PayrollBenchmarkRowCopyWithImpl<_PayrollBenchmarkRow>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayrollBenchmarkRow&&(identical(other.employeeId, employeeId) || other.employeeId == employeeId)&&(identical(other.employeeName, employeeName) || other.employeeName == employeeName)&&(identical(other.payPoint, payPoint) || other.payPoint == payPoint)&&(identical(other.dswLevel, dswLevel) || other.dswLevel == dswLevel)&&(identical(other.dswLabel, dswLabel) || other.dswLabel == dswLabel)&&(identical(other.modelStandardHourlyRate, modelStandardHourlyRate) || other.modelStandardHourlyRate == modelStandardHourlyRate)&&(identical(other.modelCostPerBillableHour, modelCostPerBillableHour) || other.modelCostPerBillableHour == modelCostPerBillableHour)&&(identical(other.currentBaseRate, currentBaseRate) || other.currentBaseRate == currentBaseRate)&&(identical(other.rateVsModelStandard, rateVsModelStandard) || other.rateVsModelStandard == rateVsModelStandard)&&(identical(other.headroom, headroom) || other.headroom == headroom)&&(identical(other.headroomPct, headroomPct) || other.headroomPct == headroomPct)&&(identical(other.belowCost, belowCost) || other.belowCost == belowCost)&&(identical(other.referenceItemName, referenceItemName) || other.referenceItemName == referenceItemName)&&(identical(other.referenceCap, referenceCap) || other.referenceCap == referenceCap)&&(identical(other.note, note) || other.note == note));
}


@override
int get hashCode => Object.hash(runtimeType,employeeId,employeeName,payPoint,dswLevel,dswLabel,modelStandardHourlyRate,modelCostPerBillableHour,currentBaseRate,rateVsModelStandard,headroom,headroomPct,belowCost,referenceItemName,referenceCap,note);

@override
String toString() {
  return 'PayrollBenchmarkRow(employeeId: $employeeId, employeeName: $employeeName, payPoint: $payPoint, dswLevel: $dswLevel, dswLabel: $dswLabel, modelStandardHourlyRate: $modelStandardHourlyRate, modelCostPerBillableHour: $modelCostPerBillableHour, currentBaseRate: $currentBaseRate, rateVsModelStandard: $rateVsModelStandard, headroom: $headroom, headroomPct: $headroomPct, belowCost: $belowCost, referenceItemName: $referenceItemName, referenceCap: $referenceCap, note: $note)';
}


}

/// @nodoc
abstract mixin class _$PayrollBenchmarkRowCopyWith<$Res> implements $PayrollBenchmarkRowCopyWith<$Res> {
  factory _$PayrollBenchmarkRowCopyWith(_PayrollBenchmarkRow value, $Res Function(_PayrollBenchmarkRow) _then) = __$PayrollBenchmarkRowCopyWithImpl;
@override @useResult
$Res call({
 String employeeId, String? employeeName, String? payPoint, String? dswLevel, String? dswLabel, double? modelStandardHourlyRate, double? modelCostPerBillableHour, double? currentBaseRate, double? rateVsModelStandard, double? headroom, double? headroomPct, bool belowCost, String? referenceItemName, double? referenceCap, String? note
});




}
/// @nodoc
class __$PayrollBenchmarkRowCopyWithImpl<$Res>
    implements _$PayrollBenchmarkRowCopyWith<$Res> {
  __$PayrollBenchmarkRowCopyWithImpl(this._self, this._then);

  final _PayrollBenchmarkRow _self;
  final $Res Function(_PayrollBenchmarkRow) _then;

/// Create a copy of PayrollBenchmarkRow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? employeeId = null,Object? employeeName = freezed,Object? payPoint = freezed,Object? dswLevel = freezed,Object? dswLabel = freezed,Object? modelStandardHourlyRate = freezed,Object? modelCostPerBillableHour = freezed,Object? currentBaseRate = freezed,Object? rateVsModelStandard = freezed,Object? headroom = freezed,Object? headroomPct = freezed,Object? belowCost = null,Object? referenceItemName = freezed,Object? referenceCap = freezed,Object? note = freezed,}) {
  return _then(_PayrollBenchmarkRow(
employeeId: null == employeeId ? _self.employeeId : employeeId // ignore: cast_nullable_to_non_nullable
as String,employeeName: freezed == employeeName ? _self.employeeName : employeeName // ignore: cast_nullable_to_non_nullable
as String?,payPoint: freezed == payPoint ? _self.payPoint : payPoint // ignore: cast_nullable_to_non_nullable
as String?,dswLevel: freezed == dswLevel ? _self.dswLevel : dswLevel // ignore: cast_nullable_to_non_nullable
as String?,dswLabel: freezed == dswLabel ? _self.dswLabel : dswLabel // ignore: cast_nullable_to_non_nullable
as String?,modelStandardHourlyRate: freezed == modelStandardHourlyRate ? _self.modelStandardHourlyRate : modelStandardHourlyRate // ignore: cast_nullable_to_non_nullable
as double?,modelCostPerBillableHour: freezed == modelCostPerBillableHour ? _self.modelCostPerBillableHour : modelCostPerBillableHour // ignore: cast_nullable_to_non_nullable
as double?,currentBaseRate: freezed == currentBaseRate ? _self.currentBaseRate : currentBaseRate // ignore: cast_nullable_to_non_nullable
as double?,rateVsModelStandard: freezed == rateVsModelStandard ? _self.rateVsModelStandard : rateVsModelStandard // ignore: cast_nullable_to_non_nullable
as double?,headroom: freezed == headroom ? _self.headroom : headroom // ignore: cast_nullable_to_non_nullable
as double?,headroomPct: freezed == headroomPct ? _self.headroomPct : headroomPct // ignore: cast_nullable_to_non_nullable
as double?,belowCost: null == belowCost ? _self.belowCost : belowCost // ignore: cast_nullable_to_non_nullable
as bool,referenceItemName: freezed == referenceItemName ? _self.referenceItemName : referenceItemName // ignore: cast_nullable_to_non_nullable
as String?,referenceCap: freezed == referenceCap ? _self.referenceCap : referenceCap // ignore: cast_nullable_to_non_nullable
as double?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$PayrollBenchmarkLevel {

 String get level; int get count; double? get modelCostPerBillableHour;
/// Create a copy of PayrollBenchmarkLevel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayrollBenchmarkLevelCopyWith<PayrollBenchmarkLevel> get copyWith => _$PayrollBenchmarkLevelCopyWithImpl<PayrollBenchmarkLevel>(this as PayrollBenchmarkLevel, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayrollBenchmarkLevel&&(identical(other.level, level) || other.level == level)&&(identical(other.count, count) || other.count == count)&&(identical(other.modelCostPerBillableHour, modelCostPerBillableHour) || other.modelCostPerBillableHour == modelCostPerBillableHour));
}


@override
int get hashCode => Object.hash(runtimeType,level,count,modelCostPerBillableHour);

@override
String toString() {
  return 'PayrollBenchmarkLevel(level: $level, count: $count, modelCostPerBillableHour: $modelCostPerBillableHour)';
}


}

/// @nodoc
abstract mixin class $PayrollBenchmarkLevelCopyWith<$Res>  {
  factory $PayrollBenchmarkLevelCopyWith(PayrollBenchmarkLevel value, $Res Function(PayrollBenchmarkLevel) _then) = _$PayrollBenchmarkLevelCopyWithImpl;
@useResult
$Res call({
 String level, int count, double? modelCostPerBillableHour
});




}
/// @nodoc
class _$PayrollBenchmarkLevelCopyWithImpl<$Res>
    implements $PayrollBenchmarkLevelCopyWith<$Res> {
  _$PayrollBenchmarkLevelCopyWithImpl(this._self, this._then);

  final PayrollBenchmarkLevel _self;
  final $Res Function(PayrollBenchmarkLevel) _then;

/// Create a copy of PayrollBenchmarkLevel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? level = null,Object? count = null,Object? modelCostPerBillableHour = freezed,}) {
  return _then(_self.copyWith(
level: null == level ? _self.level : level // ignore: cast_nullable_to_non_nullable
as String,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,modelCostPerBillableHour: freezed == modelCostPerBillableHour ? _self.modelCostPerBillableHour : modelCostPerBillableHour // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [PayrollBenchmarkLevel].
extension PayrollBenchmarkLevelPatterns on PayrollBenchmarkLevel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayrollBenchmarkLevel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayrollBenchmarkLevel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayrollBenchmarkLevel value)  $default,){
final _that = this;
switch (_that) {
case _PayrollBenchmarkLevel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayrollBenchmarkLevel value)?  $default,){
final _that = this;
switch (_that) {
case _PayrollBenchmarkLevel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String level,  int count,  double? modelCostPerBillableHour)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PayrollBenchmarkLevel() when $default != null:
return $default(_that.level,_that.count,_that.modelCostPerBillableHour);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String level,  int count,  double? modelCostPerBillableHour)  $default,) {final _that = this;
switch (_that) {
case _PayrollBenchmarkLevel():
return $default(_that.level,_that.count,_that.modelCostPerBillableHour);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String level,  int count,  double? modelCostPerBillableHour)?  $default,) {final _that = this;
switch (_that) {
case _PayrollBenchmarkLevel() when $default != null:
return $default(_that.level,_that.count,_that.modelCostPerBillableHour);case _:
  return null;

}
}

}

/// @nodoc


class _PayrollBenchmarkLevel implements PayrollBenchmarkLevel {
  const _PayrollBenchmarkLevel({required this.level, this.count = 0, this.modelCostPerBillableHour});
  

@override final  String level;
@override@JsonKey() final  int count;
@override final  double? modelCostPerBillableHour;

/// Create a copy of PayrollBenchmarkLevel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayrollBenchmarkLevelCopyWith<_PayrollBenchmarkLevel> get copyWith => __$PayrollBenchmarkLevelCopyWithImpl<_PayrollBenchmarkLevel>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayrollBenchmarkLevel&&(identical(other.level, level) || other.level == level)&&(identical(other.count, count) || other.count == count)&&(identical(other.modelCostPerBillableHour, modelCostPerBillableHour) || other.modelCostPerBillableHour == modelCostPerBillableHour));
}


@override
int get hashCode => Object.hash(runtimeType,level,count,modelCostPerBillableHour);

@override
String toString() {
  return 'PayrollBenchmarkLevel(level: $level, count: $count, modelCostPerBillableHour: $modelCostPerBillableHour)';
}


}

/// @nodoc
abstract mixin class _$PayrollBenchmarkLevelCopyWith<$Res> implements $PayrollBenchmarkLevelCopyWith<$Res> {
  factory _$PayrollBenchmarkLevelCopyWith(_PayrollBenchmarkLevel value, $Res Function(_PayrollBenchmarkLevel) _then) = __$PayrollBenchmarkLevelCopyWithImpl;
@override @useResult
$Res call({
 String level, int count, double? modelCostPerBillableHour
});




}
/// @nodoc
class __$PayrollBenchmarkLevelCopyWithImpl<$Res>
    implements _$PayrollBenchmarkLevelCopyWith<$Res> {
  __$PayrollBenchmarkLevelCopyWithImpl(this._self, this._then);

  final _PayrollBenchmarkLevel _self;
  final $Res Function(_PayrollBenchmarkLevel) _then;

/// Create a copy of PayrollBenchmarkLevel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? level = null,Object? count = null,Object? modelCostPerBillableHour = freezed,}) {
  return _then(_PayrollBenchmarkLevel(
level: null == level ? _self.level : level // ignore: cast_nullable_to_non_nullable
as String,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,modelCostPerBillableHour: freezed == modelCostPerBillableHour ? _self.modelCostPerBillableHour : modelCostPerBillableHour // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}

/// @nodoc
mixin _$PayrollBenchmarkSummary {

 String? get modelVersion; String? get referenceItemName; double? get referenceCap; int get workforceSize; int get benchmarked; int get unmapped; int get belowCostCount; double? get averageHeadroom; List<PayrollBenchmarkLevel> get byLevel; List<PayrollBenchmarkRow> get employees;
/// Create a copy of PayrollBenchmarkSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayrollBenchmarkSummaryCopyWith<PayrollBenchmarkSummary> get copyWith => _$PayrollBenchmarkSummaryCopyWithImpl<PayrollBenchmarkSummary>(this as PayrollBenchmarkSummary, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayrollBenchmarkSummary&&(identical(other.modelVersion, modelVersion) || other.modelVersion == modelVersion)&&(identical(other.referenceItemName, referenceItemName) || other.referenceItemName == referenceItemName)&&(identical(other.referenceCap, referenceCap) || other.referenceCap == referenceCap)&&(identical(other.workforceSize, workforceSize) || other.workforceSize == workforceSize)&&(identical(other.benchmarked, benchmarked) || other.benchmarked == benchmarked)&&(identical(other.unmapped, unmapped) || other.unmapped == unmapped)&&(identical(other.belowCostCount, belowCostCount) || other.belowCostCount == belowCostCount)&&(identical(other.averageHeadroom, averageHeadroom) || other.averageHeadroom == averageHeadroom)&&const DeepCollectionEquality().equals(other.byLevel, byLevel)&&const DeepCollectionEquality().equals(other.employees, employees));
}


@override
int get hashCode => Object.hash(runtimeType,modelVersion,referenceItemName,referenceCap,workforceSize,benchmarked,unmapped,belowCostCount,averageHeadroom,const DeepCollectionEquality().hash(byLevel),const DeepCollectionEquality().hash(employees));

@override
String toString() {
  return 'PayrollBenchmarkSummary(modelVersion: $modelVersion, referenceItemName: $referenceItemName, referenceCap: $referenceCap, workforceSize: $workforceSize, benchmarked: $benchmarked, unmapped: $unmapped, belowCostCount: $belowCostCount, averageHeadroom: $averageHeadroom, byLevel: $byLevel, employees: $employees)';
}


}

/// @nodoc
abstract mixin class $PayrollBenchmarkSummaryCopyWith<$Res>  {
  factory $PayrollBenchmarkSummaryCopyWith(PayrollBenchmarkSummary value, $Res Function(PayrollBenchmarkSummary) _then) = _$PayrollBenchmarkSummaryCopyWithImpl;
@useResult
$Res call({
 String? modelVersion, String? referenceItemName, double? referenceCap, int workforceSize, int benchmarked, int unmapped, int belowCostCount, double? averageHeadroom, List<PayrollBenchmarkLevel> byLevel, List<PayrollBenchmarkRow> employees
});




}
/// @nodoc
class _$PayrollBenchmarkSummaryCopyWithImpl<$Res>
    implements $PayrollBenchmarkSummaryCopyWith<$Res> {
  _$PayrollBenchmarkSummaryCopyWithImpl(this._self, this._then);

  final PayrollBenchmarkSummary _self;
  final $Res Function(PayrollBenchmarkSummary) _then;

/// Create a copy of PayrollBenchmarkSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? modelVersion = freezed,Object? referenceItemName = freezed,Object? referenceCap = freezed,Object? workforceSize = null,Object? benchmarked = null,Object? unmapped = null,Object? belowCostCount = null,Object? averageHeadroom = freezed,Object? byLevel = null,Object? employees = null,}) {
  return _then(_self.copyWith(
modelVersion: freezed == modelVersion ? _self.modelVersion : modelVersion // ignore: cast_nullable_to_non_nullable
as String?,referenceItemName: freezed == referenceItemName ? _self.referenceItemName : referenceItemName // ignore: cast_nullable_to_non_nullable
as String?,referenceCap: freezed == referenceCap ? _self.referenceCap : referenceCap // ignore: cast_nullable_to_non_nullable
as double?,workforceSize: null == workforceSize ? _self.workforceSize : workforceSize // ignore: cast_nullable_to_non_nullable
as int,benchmarked: null == benchmarked ? _self.benchmarked : benchmarked // ignore: cast_nullable_to_non_nullable
as int,unmapped: null == unmapped ? _self.unmapped : unmapped // ignore: cast_nullable_to_non_nullable
as int,belowCostCount: null == belowCostCount ? _self.belowCostCount : belowCostCount // ignore: cast_nullable_to_non_nullable
as int,averageHeadroom: freezed == averageHeadroom ? _self.averageHeadroom : averageHeadroom // ignore: cast_nullable_to_non_nullable
as double?,byLevel: null == byLevel ? _self.byLevel : byLevel // ignore: cast_nullable_to_non_nullable
as List<PayrollBenchmarkLevel>,employees: null == employees ? _self.employees : employees // ignore: cast_nullable_to_non_nullable
as List<PayrollBenchmarkRow>,
  ));
}

}


/// Adds pattern-matching-related methods to [PayrollBenchmarkSummary].
extension PayrollBenchmarkSummaryPatterns on PayrollBenchmarkSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayrollBenchmarkSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayrollBenchmarkSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayrollBenchmarkSummary value)  $default,){
final _that = this;
switch (_that) {
case _PayrollBenchmarkSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayrollBenchmarkSummary value)?  $default,){
final _that = this;
switch (_that) {
case _PayrollBenchmarkSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? modelVersion,  String? referenceItemName,  double? referenceCap,  int workforceSize,  int benchmarked,  int unmapped,  int belowCostCount,  double? averageHeadroom,  List<PayrollBenchmarkLevel> byLevel,  List<PayrollBenchmarkRow> employees)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PayrollBenchmarkSummary() when $default != null:
return $default(_that.modelVersion,_that.referenceItemName,_that.referenceCap,_that.workforceSize,_that.benchmarked,_that.unmapped,_that.belowCostCount,_that.averageHeadroom,_that.byLevel,_that.employees);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? modelVersion,  String? referenceItemName,  double? referenceCap,  int workforceSize,  int benchmarked,  int unmapped,  int belowCostCount,  double? averageHeadroom,  List<PayrollBenchmarkLevel> byLevel,  List<PayrollBenchmarkRow> employees)  $default,) {final _that = this;
switch (_that) {
case _PayrollBenchmarkSummary():
return $default(_that.modelVersion,_that.referenceItemName,_that.referenceCap,_that.workforceSize,_that.benchmarked,_that.unmapped,_that.belowCostCount,_that.averageHeadroom,_that.byLevel,_that.employees);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? modelVersion,  String? referenceItemName,  double? referenceCap,  int workforceSize,  int benchmarked,  int unmapped,  int belowCostCount,  double? averageHeadroom,  List<PayrollBenchmarkLevel> byLevel,  List<PayrollBenchmarkRow> employees)?  $default,) {final _that = this;
switch (_that) {
case _PayrollBenchmarkSummary() when $default != null:
return $default(_that.modelVersion,_that.referenceItemName,_that.referenceCap,_that.workforceSize,_that.benchmarked,_that.unmapped,_that.belowCostCount,_that.averageHeadroom,_that.byLevel,_that.employees);case _:
  return null;

}
}

}

/// @nodoc


class _PayrollBenchmarkSummary implements PayrollBenchmarkSummary {
  const _PayrollBenchmarkSummary({this.modelVersion, this.referenceItemName, this.referenceCap, this.workforceSize = 0, this.benchmarked = 0, this.unmapped = 0, this.belowCostCount = 0, this.averageHeadroom, final  List<PayrollBenchmarkLevel> byLevel = const <PayrollBenchmarkLevel>[], final  List<PayrollBenchmarkRow> employees = const <PayrollBenchmarkRow>[]}): _byLevel = byLevel,_employees = employees;
  

@override final  String? modelVersion;
@override final  String? referenceItemName;
@override final  double? referenceCap;
@override@JsonKey() final  int workforceSize;
@override@JsonKey() final  int benchmarked;
@override@JsonKey() final  int unmapped;
@override@JsonKey() final  int belowCostCount;
@override final  double? averageHeadroom;
 final  List<PayrollBenchmarkLevel> _byLevel;
@override@JsonKey() List<PayrollBenchmarkLevel> get byLevel {
  if (_byLevel is EqualUnmodifiableListView) return _byLevel;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_byLevel);
}

 final  List<PayrollBenchmarkRow> _employees;
@override@JsonKey() List<PayrollBenchmarkRow> get employees {
  if (_employees is EqualUnmodifiableListView) return _employees;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_employees);
}


/// Create a copy of PayrollBenchmarkSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayrollBenchmarkSummaryCopyWith<_PayrollBenchmarkSummary> get copyWith => __$PayrollBenchmarkSummaryCopyWithImpl<_PayrollBenchmarkSummary>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayrollBenchmarkSummary&&(identical(other.modelVersion, modelVersion) || other.modelVersion == modelVersion)&&(identical(other.referenceItemName, referenceItemName) || other.referenceItemName == referenceItemName)&&(identical(other.referenceCap, referenceCap) || other.referenceCap == referenceCap)&&(identical(other.workforceSize, workforceSize) || other.workforceSize == workforceSize)&&(identical(other.benchmarked, benchmarked) || other.benchmarked == benchmarked)&&(identical(other.unmapped, unmapped) || other.unmapped == unmapped)&&(identical(other.belowCostCount, belowCostCount) || other.belowCostCount == belowCostCount)&&(identical(other.averageHeadroom, averageHeadroom) || other.averageHeadroom == averageHeadroom)&&const DeepCollectionEquality().equals(other._byLevel, _byLevel)&&const DeepCollectionEquality().equals(other._employees, _employees));
}


@override
int get hashCode => Object.hash(runtimeType,modelVersion,referenceItemName,referenceCap,workforceSize,benchmarked,unmapped,belowCostCount,averageHeadroom,const DeepCollectionEquality().hash(_byLevel),const DeepCollectionEquality().hash(_employees));

@override
String toString() {
  return 'PayrollBenchmarkSummary(modelVersion: $modelVersion, referenceItemName: $referenceItemName, referenceCap: $referenceCap, workforceSize: $workforceSize, benchmarked: $benchmarked, unmapped: $unmapped, belowCostCount: $belowCostCount, averageHeadroom: $averageHeadroom, byLevel: $byLevel, employees: $employees)';
}


}

/// @nodoc
abstract mixin class _$PayrollBenchmarkSummaryCopyWith<$Res> implements $PayrollBenchmarkSummaryCopyWith<$Res> {
  factory _$PayrollBenchmarkSummaryCopyWith(_PayrollBenchmarkSummary value, $Res Function(_PayrollBenchmarkSummary) _then) = __$PayrollBenchmarkSummaryCopyWithImpl;
@override @useResult
$Res call({
 String? modelVersion, String? referenceItemName, double? referenceCap, int workforceSize, int benchmarked, int unmapped, int belowCostCount, double? averageHeadroom, List<PayrollBenchmarkLevel> byLevel, List<PayrollBenchmarkRow> employees
});




}
/// @nodoc
class __$PayrollBenchmarkSummaryCopyWithImpl<$Res>
    implements _$PayrollBenchmarkSummaryCopyWith<$Res> {
  __$PayrollBenchmarkSummaryCopyWithImpl(this._self, this._then);

  final _PayrollBenchmarkSummary _self;
  final $Res Function(_PayrollBenchmarkSummary) _then;

/// Create a copy of PayrollBenchmarkSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? modelVersion = freezed,Object? referenceItemName = freezed,Object? referenceCap = freezed,Object? workforceSize = null,Object? benchmarked = null,Object? unmapped = null,Object? belowCostCount = null,Object? averageHeadroom = freezed,Object? byLevel = null,Object? employees = null,}) {
  return _then(_PayrollBenchmarkSummary(
modelVersion: freezed == modelVersion ? _self.modelVersion : modelVersion // ignore: cast_nullable_to_non_nullable
as String?,referenceItemName: freezed == referenceItemName ? _self.referenceItemName : referenceItemName // ignore: cast_nullable_to_non_nullable
as String?,referenceCap: freezed == referenceCap ? _self.referenceCap : referenceCap // ignore: cast_nullable_to_non_nullable
as double?,workforceSize: null == workforceSize ? _self.workforceSize : workforceSize // ignore: cast_nullable_to_non_nullable
as int,benchmarked: null == benchmarked ? _self.benchmarked : benchmarked // ignore: cast_nullable_to_non_nullable
as int,unmapped: null == unmapped ? _self.unmapped : unmapped // ignore: cast_nullable_to_non_nullable
as int,belowCostCount: null == belowCostCount ? _self.belowCostCount : belowCostCount // ignore: cast_nullable_to_non_nullable
as int,averageHeadroom: freezed == averageHeadroom ? _self.averageHeadroom : averageHeadroom // ignore: cast_nullable_to_non_nullable
as double?,byLevel: null == byLevel ? _self._byLevel : byLevel // ignore: cast_nullable_to_non_nullable
as List<PayrollBenchmarkLevel>,employees: null == employees ? _self._employees : employees // ignore: cast_nullable_to_non_nullable
as List<PayrollBenchmarkRow>,
  ));
}


}

/// @nodoc
mixin _$PayrollAdjustmentState {

 List<PayrollAdjustmentItem> get adjustments; bool get isLoading; bool get isMutating; String? get error; List<PayrollPreviewRow> get previewRows; bool get previewLoading; PayrollBenchmarkSummary? get benchmark; bool get benchmarkLoading;
/// Create a copy of PayrollAdjustmentState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayrollAdjustmentStateCopyWith<PayrollAdjustmentState> get copyWith => _$PayrollAdjustmentStateCopyWithImpl<PayrollAdjustmentState>(this as PayrollAdjustmentState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayrollAdjustmentState&&const DeepCollectionEquality().equals(other.adjustments, adjustments)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isMutating, isMutating) || other.isMutating == isMutating)&&(identical(other.error, error) || other.error == error)&&const DeepCollectionEquality().equals(other.previewRows, previewRows)&&(identical(other.previewLoading, previewLoading) || other.previewLoading == previewLoading)&&(identical(other.benchmark, benchmark) || other.benchmark == benchmark)&&(identical(other.benchmarkLoading, benchmarkLoading) || other.benchmarkLoading == benchmarkLoading));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(adjustments),isLoading,isMutating,error,const DeepCollectionEquality().hash(previewRows),previewLoading,benchmark,benchmarkLoading);

@override
String toString() {
  return 'PayrollAdjustmentState(adjustments: $adjustments, isLoading: $isLoading, isMutating: $isMutating, error: $error, previewRows: $previewRows, previewLoading: $previewLoading, benchmark: $benchmark, benchmarkLoading: $benchmarkLoading)';
}


}

/// @nodoc
abstract mixin class $PayrollAdjustmentStateCopyWith<$Res>  {
  factory $PayrollAdjustmentStateCopyWith(PayrollAdjustmentState value, $Res Function(PayrollAdjustmentState) _then) = _$PayrollAdjustmentStateCopyWithImpl;
@useResult
$Res call({
 List<PayrollAdjustmentItem> adjustments, bool isLoading, bool isMutating, String? error, List<PayrollPreviewRow> previewRows, bool previewLoading, PayrollBenchmarkSummary? benchmark, bool benchmarkLoading
});


$PayrollBenchmarkSummaryCopyWith<$Res>? get benchmark;

}
/// @nodoc
class _$PayrollAdjustmentStateCopyWithImpl<$Res>
    implements $PayrollAdjustmentStateCopyWith<$Res> {
  _$PayrollAdjustmentStateCopyWithImpl(this._self, this._then);

  final PayrollAdjustmentState _self;
  final $Res Function(PayrollAdjustmentState) _then;

/// Create a copy of PayrollAdjustmentState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? adjustments = null,Object? isLoading = null,Object? isMutating = null,Object? error = freezed,Object? previewRows = null,Object? previewLoading = null,Object? benchmark = freezed,Object? benchmarkLoading = null,}) {
  return _then(_self.copyWith(
adjustments: null == adjustments ? _self.adjustments : adjustments // ignore: cast_nullable_to_non_nullable
as List<PayrollAdjustmentItem>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isMutating: null == isMutating ? _self.isMutating : isMutating // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,previewRows: null == previewRows ? _self.previewRows : previewRows // ignore: cast_nullable_to_non_nullable
as List<PayrollPreviewRow>,previewLoading: null == previewLoading ? _self.previewLoading : previewLoading // ignore: cast_nullable_to_non_nullable
as bool,benchmark: freezed == benchmark ? _self.benchmark : benchmark // ignore: cast_nullable_to_non_nullable
as PayrollBenchmarkSummary?,benchmarkLoading: null == benchmarkLoading ? _self.benchmarkLoading : benchmarkLoading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of PayrollAdjustmentState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayrollBenchmarkSummaryCopyWith<$Res>? get benchmark {
    if (_self.benchmark == null) {
    return null;
  }

  return $PayrollBenchmarkSummaryCopyWith<$Res>(_self.benchmark!, (value) {
    return _then(_self.copyWith(benchmark: value));
  });
}
}


/// Adds pattern-matching-related methods to [PayrollAdjustmentState].
extension PayrollAdjustmentStatePatterns on PayrollAdjustmentState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayrollAdjustmentState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayrollAdjustmentState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayrollAdjustmentState value)  $default,){
final _that = this;
switch (_that) {
case _PayrollAdjustmentState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayrollAdjustmentState value)?  $default,){
final _that = this;
switch (_that) {
case _PayrollAdjustmentState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<PayrollAdjustmentItem> adjustments,  bool isLoading,  bool isMutating,  String? error,  List<PayrollPreviewRow> previewRows,  bool previewLoading,  PayrollBenchmarkSummary? benchmark,  bool benchmarkLoading)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PayrollAdjustmentState() when $default != null:
return $default(_that.adjustments,_that.isLoading,_that.isMutating,_that.error,_that.previewRows,_that.previewLoading,_that.benchmark,_that.benchmarkLoading);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<PayrollAdjustmentItem> adjustments,  bool isLoading,  bool isMutating,  String? error,  List<PayrollPreviewRow> previewRows,  bool previewLoading,  PayrollBenchmarkSummary? benchmark,  bool benchmarkLoading)  $default,) {final _that = this;
switch (_that) {
case _PayrollAdjustmentState():
return $default(_that.adjustments,_that.isLoading,_that.isMutating,_that.error,_that.previewRows,_that.previewLoading,_that.benchmark,_that.benchmarkLoading);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<PayrollAdjustmentItem> adjustments,  bool isLoading,  bool isMutating,  String? error,  List<PayrollPreviewRow> previewRows,  bool previewLoading,  PayrollBenchmarkSummary? benchmark,  bool benchmarkLoading)?  $default,) {final _that = this;
switch (_that) {
case _PayrollAdjustmentState() when $default != null:
return $default(_that.adjustments,_that.isLoading,_that.isMutating,_that.error,_that.previewRows,_that.previewLoading,_that.benchmark,_that.benchmarkLoading);case _:
  return null;

}
}

}

/// @nodoc


class _PayrollAdjustmentState implements PayrollAdjustmentState {
  const _PayrollAdjustmentState({final  List<PayrollAdjustmentItem> adjustments = const <PayrollAdjustmentItem>[], this.isLoading = false, this.isMutating = false, this.error, final  List<PayrollPreviewRow> previewRows = const <PayrollPreviewRow>[], this.previewLoading = false, this.benchmark, this.benchmarkLoading = false}): _adjustments = adjustments,_previewRows = previewRows;
  

 final  List<PayrollAdjustmentItem> _adjustments;
@override@JsonKey() List<PayrollAdjustmentItem> get adjustments {
  if (_adjustments is EqualUnmodifiableListView) return _adjustments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_adjustments);
}

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  bool isMutating;
@override final  String? error;
 final  List<PayrollPreviewRow> _previewRows;
@override@JsonKey() List<PayrollPreviewRow> get previewRows {
  if (_previewRows is EqualUnmodifiableListView) return _previewRows;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_previewRows);
}

@override@JsonKey() final  bool previewLoading;
@override final  PayrollBenchmarkSummary? benchmark;
@override@JsonKey() final  bool benchmarkLoading;

/// Create a copy of PayrollAdjustmentState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayrollAdjustmentStateCopyWith<_PayrollAdjustmentState> get copyWith => __$PayrollAdjustmentStateCopyWithImpl<_PayrollAdjustmentState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayrollAdjustmentState&&const DeepCollectionEquality().equals(other._adjustments, _adjustments)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isMutating, isMutating) || other.isMutating == isMutating)&&(identical(other.error, error) || other.error == error)&&const DeepCollectionEquality().equals(other._previewRows, _previewRows)&&(identical(other.previewLoading, previewLoading) || other.previewLoading == previewLoading)&&(identical(other.benchmark, benchmark) || other.benchmark == benchmark)&&(identical(other.benchmarkLoading, benchmarkLoading) || other.benchmarkLoading == benchmarkLoading));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_adjustments),isLoading,isMutating,error,const DeepCollectionEquality().hash(_previewRows),previewLoading,benchmark,benchmarkLoading);

@override
String toString() {
  return 'PayrollAdjustmentState(adjustments: $adjustments, isLoading: $isLoading, isMutating: $isMutating, error: $error, previewRows: $previewRows, previewLoading: $previewLoading, benchmark: $benchmark, benchmarkLoading: $benchmarkLoading)';
}


}

/// @nodoc
abstract mixin class _$PayrollAdjustmentStateCopyWith<$Res> implements $PayrollAdjustmentStateCopyWith<$Res> {
  factory _$PayrollAdjustmentStateCopyWith(_PayrollAdjustmentState value, $Res Function(_PayrollAdjustmentState) _then) = __$PayrollAdjustmentStateCopyWithImpl;
@override @useResult
$Res call({
 List<PayrollAdjustmentItem> adjustments, bool isLoading, bool isMutating, String? error, List<PayrollPreviewRow> previewRows, bool previewLoading, PayrollBenchmarkSummary? benchmark, bool benchmarkLoading
});


@override $PayrollBenchmarkSummaryCopyWith<$Res>? get benchmark;

}
/// @nodoc
class __$PayrollAdjustmentStateCopyWithImpl<$Res>
    implements _$PayrollAdjustmentStateCopyWith<$Res> {
  __$PayrollAdjustmentStateCopyWithImpl(this._self, this._then);

  final _PayrollAdjustmentState _self;
  final $Res Function(_PayrollAdjustmentState) _then;

/// Create a copy of PayrollAdjustmentState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? adjustments = null,Object? isLoading = null,Object? isMutating = null,Object? error = freezed,Object? previewRows = null,Object? previewLoading = null,Object? benchmark = freezed,Object? benchmarkLoading = null,}) {
  return _then(_PayrollAdjustmentState(
adjustments: null == adjustments ? _self._adjustments : adjustments // ignore: cast_nullable_to_non_nullable
as List<PayrollAdjustmentItem>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isMutating: null == isMutating ? _self.isMutating : isMutating // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,previewRows: null == previewRows ? _self._previewRows : previewRows // ignore: cast_nullable_to_non_nullable
as List<PayrollPreviewRow>,previewLoading: null == previewLoading ? _self.previewLoading : previewLoading // ignore: cast_nullable_to_non_nullable
as bool,benchmark: freezed == benchmark ? _self.benchmark : benchmark // ignore: cast_nullable_to_non_nullable
as PayrollBenchmarkSummary?,benchmarkLoading: null == benchmarkLoading ? _self.benchmarkLoading : benchmarkLoading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of PayrollAdjustmentState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayrollBenchmarkSummaryCopyWith<$Res>? get benchmark {
    if (_self.benchmark == null) {
    return null;
  }

  return $PayrollBenchmarkSummaryCopyWith<$Res>(_self.benchmark!, (value) {
    return _then(_self.copyWith(benchmark: value));
  });
}
}

// dart format on
