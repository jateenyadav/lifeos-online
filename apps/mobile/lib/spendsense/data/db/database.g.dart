// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $BankAccountsTable extends BankAccounts with TableInfo<$BankAccountsTable, BankAccount> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BankAccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _bankNameMeta = const VerificationMeta('bankName');
  @override
  late final GeneratedColumn<String> bankName = GeneratedColumn<String>(
    'bank_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 80),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nicknameMeta = const VerificationMeta('nickname');
  @override
  late final GeneratedColumn<String> nickname = GeneratedColumn<String>(
    'nickname',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 80),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _suffixMeta = const VerificationMeta('suffix');
  @override
  late final GeneratedColumn<String> suffix = GeneratedColumn<String>(
    'suffix',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 6),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountTypeMeta = const VerificationMeta('accountType');
  @override
  late final GeneratedColumn<String> accountType = GeneratedColumn<String>(
    'account_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openingBalancePaiseMeta = const VerificationMeta('openingBalancePaise');
  @override
  late final GeneratedColumn<int> openingBalancePaise = GeneratedColumn<int>(
    'opening_balance_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('INR'),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _colorValueMeta = const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
    'color_value',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _needsConfirmMeta = const VerificationMeta('needsConfirm');
  @override
  late final GeneratedColumn<bool> needsConfirm = GeneratedColumn<bool>(
    'needs_confirm',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("needs_confirm" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _ownerNameMeta = const VerificationMeta('ownerName');
  @override
  late final GeneratedColumn<String> ownerName = GeneratedColumn<String>(
    'owner_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _followBankBalanceMeta = const VerificationMeta('followBankBalance');
  @override
  late final GeneratedColumn<bool> followBankBalance = GeneratedColumn<bool>(
    'follow_bank_balance',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("follow_bank_balance" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bankName,
    nickname,
    suffix,
    accountType,
    openingBalancePaise,
    currency,
    isActive,
    colorValue,
    createdAt,
    needsConfirm,
    ownerName,
    followBankBalance,
    uid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bank_accounts';
  @override
  VerificationContext validateIntegrity(Insertable<BankAccount> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('bank_name')) {
      context.handle(_bankNameMeta, bankName.isAcceptableOrUnknown(data['bank_name']!, _bankNameMeta));
    } else if (isInserting) {
      context.missing(_bankNameMeta);
    }
    if (data.containsKey('nickname')) {
      context.handle(_nicknameMeta, nickname.isAcceptableOrUnknown(data['nickname']!, _nicknameMeta));
    } else if (isInserting) {
      context.missing(_nicknameMeta);
    }
    if (data.containsKey('suffix')) {
      context.handle(_suffixMeta, suffix.isAcceptableOrUnknown(data['suffix']!, _suffixMeta));
    }
    if (data.containsKey('account_type')) {
      context.handle(_accountTypeMeta, accountType.isAcceptableOrUnknown(data['account_type']!, _accountTypeMeta));
    } else if (isInserting) {
      context.missing(_accountTypeMeta);
    }
    if (data.containsKey('opening_balance_paise')) {
      context.handle(
        _openingBalancePaiseMeta,
        openingBalancePaise.isAcceptableOrUnknown(data['opening_balance_paise']!, _openingBalancePaiseMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta, currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta, isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('color_value')) {
      context.handle(_colorValueMeta, colorValue.isAcceptableOrUnknown(data['color_value']!, _colorValueMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('needs_confirm')) {
      context.handle(_needsConfirmMeta, needsConfirm.isAcceptableOrUnknown(data['needs_confirm']!, _needsConfirmMeta));
    }
    if (data.containsKey('owner_name')) {
      context.handle(_ownerNameMeta, ownerName.isAcceptableOrUnknown(data['owner_name']!, _ownerNameMeta));
    }
    if (data.containsKey('follow_bank_balance')) {
      context.handle(
        _followBankBalanceMeta,
        followBankBalance.isAcceptableOrUnknown(data['follow_bank_balance']!, _followBankBalanceMeta),
      );
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BankAccount map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BankAccount(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      bankName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}bank_name'])!,
      nickname: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}nickname'])!,
      suffix: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}suffix']),
      accountType: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_type'])!,
      openingBalancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opening_balance_paise'],
      )!,
      currency: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      isActive: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      colorValue: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}color_value']),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      needsConfirm: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}needs_confirm'])!,
      ownerName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}owner_name']),
      followBankBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}follow_bank_balance'],
      )!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $BankAccountsTable createAlias(String alias) {
    return $BankAccountsTable(attachedDatabase, alias);
  }
}

class BankAccount extends DataClass implements Insertable<BankAccount> {
  final int id;
  final String bankName;
  final String nickname;
  final String? suffix;
  final String accountType;
  final int openingBalancePaise;
  final String currency;
  final bool isActive;
  final int? colorValue;
  final DateTime createdAt;

  /// Found automatically from a bank message; the user has not confirmed it yet.
  final bool needsConfirm;

  /// Add-on / someone else's card or account: spends on it are owed to this person.
  final String? ownerName;

  /// Keep the app balance equal to the balance in the bank's SMS.
  final bool followBankBalance;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const BankAccount({
    required this.id,
    required this.bankName,
    required this.nickname,
    this.suffix,
    required this.accountType,
    required this.openingBalancePaise,
    required this.currency,
    required this.isActive,
    this.colorValue,
    required this.createdAt,
    required this.needsConfirm,
    this.ownerName,
    required this.followBankBalance,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['bank_name'] = Variable<String>(bankName);
    map['nickname'] = Variable<String>(nickname);
    if (!nullToAbsent || suffix != null) {
      map['suffix'] = Variable<String>(suffix);
    }
    map['account_type'] = Variable<String>(accountType);
    map['opening_balance_paise'] = Variable<int>(openingBalancePaise);
    map['currency'] = Variable<String>(currency);
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || colorValue != null) {
      map['color_value'] = Variable<int>(colorValue);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['needs_confirm'] = Variable<bool>(needsConfirm);
    if (!nullToAbsent || ownerName != null) {
      map['owner_name'] = Variable<String>(ownerName);
    }
    map['follow_bank_balance'] = Variable<bool>(followBankBalance);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  BankAccountsCompanion toCompanion(bool nullToAbsent) {
    return BankAccountsCompanion(
      id: Value(id),
      bankName: Value(bankName),
      nickname: Value(nickname),
      suffix: suffix == null && nullToAbsent ? const Value.absent() : Value(suffix),
      accountType: Value(accountType),
      openingBalancePaise: Value(openingBalancePaise),
      currency: Value(currency),
      isActive: Value(isActive),
      colorValue: colorValue == null && nullToAbsent ? const Value.absent() : Value(colorValue),
      createdAt: Value(createdAt),
      needsConfirm: Value(needsConfirm),
      ownerName: ownerName == null && nullToAbsent ? const Value.absent() : Value(ownerName),
      followBankBalance: Value(followBankBalance),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory BankAccount.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BankAccount(
      id: serializer.fromJson<int>(json['id']),
      bankName: serializer.fromJson<String>(json['bankName']),
      nickname: serializer.fromJson<String>(json['nickname']),
      suffix: serializer.fromJson<String?>(json['suffix']),
      accountType: serializer.fromJson<String>(json['accountType']),
      openingBalancePaise: serializer.fromJson<int>(json['openingBalancePaise']),
      currency: serializer.fromJson<String>(json['currency']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      colorValue: serializer.fromJson<int?>(json['colorValue']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      needsConfirm: serializer.fromJson<bool>(json['needsConfirm']),
      ownerName: serializer.fromJson<String?>(json['ownerName']),
      followBankBalance: serializer.fromJson<bool>(json['followBankBalance']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bankName': serializer.toJson<String>(bankName),
      'nickname': serializer.toJson<String>(nickname),
      'suffix': serializer.toJson<String?>(suffix),
      'accountType': serializer.toJson<String>(accountType),
      'openingBalancePaise': serializer.toJson<int>(openingBalancePaise),
      'currency': serializer.toJson<String>(currency),
      'isActive': serializer.toJson<bool>(isActive),
      'colorValue': serializer.toJson<int?>(colorValue),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'needsConfirm': serializer.toJson<bool>(needsConfirm),
      'ownerName': serializer.toJson<String?>(ownerName),
      'followBankBalance': serializer.toJson<bool>(followBankBalance),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  BankAccount copyWith({
    int? id,
    String? bankName,
    String? nickname,
    Value<String?> suffix = const Value.absent(),
    String? accountType,
    int? openingBalancePaise,
    String? currency,
    bool? isActive,
    Value<int?> colorValue = const Value.absent(),
    DateTime? createdAt,
    bool? needsConfirm,
    Value<String?> ownerName = const Value.absent(),
    bool? followBankBalance,
    Value<String?> uid = const Value.absent(),
  }) => BankAccount(
    id: id ?? this.id,
    bankName: bankName ?? this.bankName,
    nickname: nickname ?? this.nickname,
    suffix: suffix.present ? suffix.value : this.suffix,
    accountType: accountType ?? this.accountType,
    openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
    currency: currency ?? this.currency,
    isActive: isActive ?? this.isActive,
    colorValue: colorValue.present ? colorValue.value : this.colorValue,
    createdAt: createdAt ?? this.createdAt,
    needsConfirm: needsConfirm ?? this.needsConfirm,
    ownerName: ownerName.present ? ownerName.value : this.ownerName,
    followBankBalance: followBankBalance ?? this.followBankBalance,
    uid: uid.present ? uid.value : this.uid,
  );
  BankAccount copyWithCompanion(BankAccountsCompanion data) {
    return BankAccount(
      id: data.id.present ? data.id.value : this.id,
      bankName: data.bankName.present ? data.bankName.value : this.bankName,
      nickname: data.nickname.present ? data.nickname.value : this.nickname,
      suffix: data.suffix.present ? data.suffix.value : this.suffix,
      accountType: data.accountType.present ? data.accountType.value : this.accountType,
      openingBalancePaise: data.openingBalancePaise.present ? data.openingBalancePaise.value : this.openingBalancePaise,
      currency: data.currency.present ? data.currency.value : this.currency,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      colorValue: data.colorValue.present ? data.colorValue.value : this.colorValue,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      needsConfirm: data.needsConfirm.present ? data.needsConfirm.value : this.needsConfirm,
      ownerName: data.ownerName.present ? data.ownerName.value : this.ownerName,
      followBankBalance: data.followBankBalance.present ? data.followBankBalance.value : this.followBankBalance,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BankAccount(')
          ..write('id: $id, ')
          ..write('bankName: $bankName, ')
          ..write('nickname: $nickname, ')
          ..write('suffix: $suffix, ')
          ..write('accountType: $accountType, ')
          ..write('openingBalancePaise: $openingBalancePaise, ')
          ..write('currency: $currency, ')
          ..write('isActive: $isActive, ')
          ..write('colorValue: $colorValue, ')
          ..write('createdAt: $createdAt, ')
          ..write('needsConfirm: $needsConfirm, ')
          ..write('ownerName: $ownerName, ')
          ..write('followBankBalance: $followBankBalance, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bankName,
    nickname,
    suffix,
    accountType,
    openingBalancePaise,
    currency,
    isActive,
    colorValue,
    createdAt,
    needsConfirm,
    ownerName,
    followBankBalance,
    uid,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BankAccount &&
          other.id == this.id &&
          other.bankName == this.bankName &&
          other.nickname == this.nickname &&
          other.suffix == this.suffix &&
          other.accountType == this.accountType &&
          other.openingBalancePaise == this.openingBalancePaise &&
          other.currency == this.currency &&
          other.isActive == this.isActive &&
          other.colorValue == this.colorValue &&
          other.createdAt == this.createdAt &&
          other.needsConfirm == this.needsConfirm &&
          other.ownerName == this.ownerName &&
          other.followBankBalance == this.followBankBalance &&
          other.uid == this.uid);
}

class BankAccountsCompanion extends UpdateCompanion<BankAccount> {
  final Value<int> id;
  final Value<String> bankName;
  final Value<String> nickname;
  final Value<String?> suffix;
  final Value<String> accountType;
  final Value<int> openingBalancePaise;
  final Value<String> currency;
  final Value<bool> isActive;
  final Value<int?> colorValue;
  final Value<DateTime> createdAt;
  final Value<bool> needsConfirm;
  final Value<String?> ownerName;
  final Value<bool> followBankBalance;
  final Value<String?> uid;
  const BankAccountsCompanion({
    this.id = const Value.absent(),
    this.bankName = const Value.absent(),
    this.nickname = const Value.absent(),
    this.suffix = const Value.absent(),
    this.accountType = const Value.absent(),
    this.openingBalancePaise = const Value.absent(),
    this.currency = const Value.absent(),
    this.isActive = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.needsConfirm = const Value.absent(),
    this.ownerName = const Value.absent(),
    this.followBankBalance = const Value.absent(),
    this.uid = const Value.absent(),
  });
  BankAccountsCompanion.insert({
    this.id = const Value.absent(),
    required String bankName,
    required String nickname,
    this.suffix = const Value.absent(),
    required String accountType,
    this.openingBalancePaise = const Value.absent(),
    this.currency = const Value.absent(),
    this.isActive = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.needsConfirm = const Value.absent(),
    this.ownerName = const Value.absent(),
    this.followBankBalance = const Value.absent(),
    this.uid = const Value.absent(),
  }) : bankName = Value(bankName),
       nickname = Value(nickname),
       accountType = Value(accountType);
  static Insertable<BankAccount> custom({
    Expression<int>? id,
    Expression<String>? bankName,
    Expression<String>? nickname,
    Expression<String>? suffix,
    Expression<String>? accountType,
    Expression<int>? openingBalancePaise,
    Expression<String>? currency,
    Expression<bool>? isActive,
    Expression<int>? colorValue,
    Expression<DateTime>? createdAt,
    Expression<bool>? needsConfirm,
    Expression<String>? ownerName,
    Expression<bool>? followBankBalance,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bankName != null) 'bank_name': bankName,
      if (nickname != null) 'nickname': nickname,
      if (suffix != null) 'suffix': suffix,
      if (accountType != null) 'account_type': accountType,
      if (openingBalancePaise != null) 'opening_balance_paise': openingBalancePaise,
      if (currency != null) 'currency': currency,
      if (isActive != null) 'is_active': isActive,
      if (colorValue != null) 'color_value': colorValue,
      if (createdAt != null) 'created_at': createdAt,
      if (needsConfirm != null) 'needs_confirm': needsConfirm,
      if (ownerName != null) 'owner_name': ownerName,
      if (followBankBalance != null) 'follow_bank_balance': followBankBalance,
      if (uid != null) 'uid': uid,
    });
  }

  BankAccountsCompanion copyWith({
    Value<int>? id,
    Value<String>? bankName,
    Value<String>? nickname,
    Value<String?>? suffix,
    Value<String>? accountType,
    Value<int>? openingBalancePaise,
    Value<String>? currency,
    Value<bool>? isActive,
    Value<int?>? colorValue,
    Value<DateTime>? createdAt,
    Value<bool>? needsConfirm,
    Value<String?>? ownerName,
    Value<bool>? followBankBalance,
    Value<String?>? uid,
  }) {
    return BankAccountsCompanion(
      id: id ?? this.id,
      bankName: bankName ?? this.bankName,
      nickname: nickname ?? this.nickname,
      suffix: suffix ?? this.suffix,
      accountType: accountType ?? this.accountType,
      openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
      currency: currency ?? this.currency,
      isActive: isActive ?? this.isActive,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
      needsConfirm: needsConfirm ?? this.needsConfirm,
      ownerName: ownerName ?? this.ownerName,
      followBankBalance: followBankBalance ?? this.followBankBalance,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bankName.present) {
      map['bank_name'] = Variable<String>(bankName.value);
    }
    if (nickname.present) {
      map['nickname'] = Variable<String>(nickname.value);
    }
    if (suffix.present) {
      map['suffix'] = Variable<String>(suffix.value);
    }
    if (accountType.present) {
      map['account_type'] = Variable<String>(accountType.value);
    }
    if (openingBalancePaise.present) {
      map['opening_balance_paise'] = Variable<int>(openingBalancePaise.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (needsConfirm.present) {
      map['needs_confirm'] = Variable<bool>(needsConfirm.value);
    }
    if (ownerName.present) {
      map['owner_name'] = Variable<String>(ownerName.value);
    }
    if (followBankBalance.present) {
      map['follow_bank_balance'] = Variable<bool>(followBankBalance.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BankAccountsCompanion(')
          ..write('id: $id, ')
          ..write('bankName: $bankName, ')
          ..write('nickname: $nickname, ')
          ..write('suffix: $suffix, ')
          ..write('accountType: $accountType, ')
          ..write('openingBalancePaise: $openingBalancePaise, ')
          ..write('currency: $currency, ')
          ..write('isActive: $isActive, ')
          ..write('colorValue: $colorValue, ')
          ..write('createdAt: $createdAt, ')
          ..write('needsConfirm: $needsConfirm, ')
          ..write('ownerName: $ownerName, ')
          ..write('followBankBalance: $followBankBalance, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _iconCodeMeta = const VerificationMeta('iconCode');
  @override
  late final GeneratedColumn<int> iconCode = GeneratedColumn<int>(
    'icon_code',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorValueMeta = const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
    'color_value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('expense'),
  );
  static const VerificationMeta _isSystemMeta = const VerificationMeta('isSystem');
  @override
  late final GeneratedColumn<bool> isSystem = GeneratedColumn<bool>(
    'is_system',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_system" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, iconCode, colorValue, kind, isSystem, sortOrder, uid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(Insertable<Category> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon_code')) {
      context.handle(_iconCodeMeta, iconCode.isAcceptableOrUnknown(data['icon_code']!, _iconCodeMeta));
    } else if (isInserting) {
      context.missing(_iconCodeMeta);
    }
    if (data.containsKey('color_value')) {
      context.handle(_colorValueMeta, colorValue.isAcceptableOrUnknown(data['color_value']!, _colorValueMeta));
    } else if (isInserting) {
      context.missing(_colorValueMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    }
    if (data.containsKey('is_system')) {
      context.handle(_isSystemMeta, isSystem.isAcceptableOrUnknown(data['is_system']!, _isSystemMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta, sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      iconCode: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}icon_code'])!,
      colorValue: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      isSystem: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_system'])!,
      sortOrder: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Category extends DataClass implements Insertable<Category> {
  final int id;
  final String name;
  final int iconCode;
  final int colorValue;
  final String kind;
  final bool isSystem;
  final int sortOrder;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const Category({
    required this.id,
    required this.name,
    required this.iconCode,
    required this.colorValue,
    required this.kind,
    required this.isSystem,
    required this.sortOrder,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon_code'] = Variable<int>(iconCode);
    map['color_value'] = Variable<int>(colorValue);
    map['kind'] = Variable<String>(kind);
    map['is_system'] = Variable<bool>(isSystem);
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      iconCode: Value(iconCode),
      colorValue: Value(colorValue),
      kind: Value(kind),
      isSystem: Value(isSystem),
      sortOrder: Value(sortOrder),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory Category.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      iconCode: serializer.fromJson<int>(json['iconCode']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      kind: serializer.fromJson<String>(json['kind']),
      isSystem: serializer.fromJson<bool>(json['isSystem']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'iconCode': serializer.toJson<int>(iconCode),
      'colorValue': serializer.toJson<int>(colorValue),
      'kind': serializer.toJson<String>(kind),
      'isSystem': serializer.toJson<bool>(isSystem),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  Category copyWith({
    int? id,
    String? name,
    int? iconCode,
    int? colorValue,
    String? kind,
    bool? isSystem,
    int? sortOrder,
    Value<String?> uid = const Value.absent(),
  }) => Category(
    id: id ?? this.id,
    name: name ?? this.name,
    iconCode: iconCode ?? this.iconCode,
    colorValue: colorValue ?? this.colorValue,
    kind: kind ?? this.kind,
    isSystem: isSystem ?? this.isSystem,
    sortOrder: sortOrder ?? this.sortOrder,
    uid: uid.present ? uid.value : this.uid,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      iconCode: data.iconCode.present ? data.iconCode.value : this.iconCode,
      colorValue: data.colorValue.present ? data.colorValue.value : this.colorValue,
      kind: data.kind.present ? data.kind.value : this.kind,
      isSystem: data.isSystem.present ? data.isSystem.value : this.isSystem,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconCode: $iconCode, ')
          ..write('colorValue: $colorValue, ')
          ..write('kind: $kind, ')
          ..write('isSystem: $isSystem, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, iconCode, colorValue, kind, isSystem, sortOrder, uid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == this.id &&
          other.name == this.name &&
          other.iconCode == this.iconCode &&
          other.colorValue == this.colorValue &&
          other.kind == this.kind &&
          other.isSystem == this.isSystem &&
          other.sortOrder == this.sortOrder &&
          other.uid == this.uid);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> iconCode;
  final Value<int> colorValue;
  final Value<String> kind;
  final Value<bool> isSystem;
  final Value<int> sortOrder;
  final Value<String?> uid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.kind = const Value.absent(),
    this.isSystem = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.uid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int iconCode,
    required int colorValue,
    this.kind = const Value.absent(),
    this.isSystem = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.uid = const Value.absent(),
  }) : name = Value(name),
       iconCode = Value(iconCode),
       colorValue = Value(colorValue);
  static Insertable<Category> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? iconCode,
    Expression<int>? colorValue,
    Expression<String>? kind,
    Expression<bool>? isSystem,
    Expression<int>? sortOrder,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (iconCode != null) 'icon_code': iconCode,
      if (colorValue != null) 'color_value': colorValue,
      if (kind != null) 'kind': kind,
      if (isSystem != null) 'is_system': isSystem,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (uid != null) 'uid': uid,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? iconCode,
    Value<int>? colorValue,
    Value<String>? kind,
    Value<bool>? isSystem,
    Value<int>? sortOrder,
    Value<String?>? uid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      kind: kind ?? this.kind,
      isSystem: isSystem ?? this.isSystem,
      sortOrder: sortOrder ?? this.sortOrder,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iconCode.present) {
      map['icon_code'] = Variable<int>(iconCode.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (isSystem.present) {
      map['is_system'] = Variable<bool>(isSystem.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconCode: $iconCode, ')
          ..write('colorValue: $colorValue, ')
          ..write('kind: $kind, ')
          ..write('isSystem: $isSystem, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $MerchantsTable extends Merchants with TableInfo<$MerchantsTable, Merchant> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta('displayName');
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _normalizedKeyMeta = const VerificationMeta('normalizedKey');
  @override
  late final GeneratedColumn<String> normalizedKey = GeneratedColumn<String>(
    'normalized_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES categories (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _upiIdMeta = const VerificationMeta('upiId');
  @override
  late final GeneratedColumn<String> upiId = GeneratedColumn<String>(
    'upi_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _txnCountMeta = const VerificationMeta('txnCount');
  @override
  late final GeneratedColumn<int> txnCount = GeneratedColumn<int>(
    'txn_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    normalizedKey,
    categoryId,
    upiId,
    notes,
    txnCount,
    createdAt,
    updatedAt,
    uid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchants';
  @override
  VerificationContext validateIntegrity(Insertable<Merchant> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('display_name')) {
      context.handle(_displayNameMeta, displayName.isAcceptableOrUnknown(data['display_name']!, _displayNameMeta));
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('normalized_key')) {
      context.handle(
        _normalizedKeyMeta,
        normalizedKey.isAcceptableOrUnknown(data['normalized_key']!, _normalizedKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_normalizedKeyMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(_categoryIdMeta, categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('upi_id')) {
      context.handle(_upiIdMeta, upiId.isAcceptableOrUnknown(data['upi_id']!, _upiIdMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('txn_count')) {
      context.handle(_txnCountMeta, txnCount.isAcceptableOrUnknown(data['txn_count']!, _txnCountMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Merchant map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Merchant(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      displayName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}display_name'])!,
      normalizedKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}normalized_key'])!,
      categoryId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}category_id']),
      upiId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}upi_id']),
      notes: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}notes']),
      txnCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}txn_count'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $MerchantsTable createAlias(String alias) {
    return $MerchantsTable(attachedDatabase, alias);
  }
}

class Merchant extends DataClass implements Insertable<Merchant> {
  final int id;
  final String displayName;
  final String normalizedKey;
  final int? categoryId;
  final String? upiId;
  final String? notes;
  final int txnCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const Merchant({
    required this.id,
    required this.displayName,
    required this.normalizedKey,
    this.categoryId,
    this.upiId,
    this.notes,
    required this.txnCount,
    required this.createdAt,
    required this.updatedAt,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['display_name'] = Variable<String>(displayName);
    map['normalized_key'] = Variable<String>(normalizedKey);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    if (!nullToAbsent || upiId != null) {
      map['upi_id'] = Variable<String>(upiId);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['txn_count'] = Variable<int>(txnCount);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  MerchantsCompanion toCompanion(bool nullToAbsent) {
    return MerchantsCompanion(
      id: Value(id),
      displayName: Value(displayName),
      normalizedKey: Value(normalizedKey),
      categoryId: categoryId == null && nullToAbsent ? const Value.absent() : Value(categoryId),
      upiId: upiId == null && nullToAbsent ? const Value.absent() : Value(upiId),
      notes: notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      txnCount: Value(txnCount),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory Merchant.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Merchant(
      id: serializer.fromJson<int>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      normalizedKey: serializer.fromJson<String>(json['normalizedKey']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      upiId: serializer.fromJson<String?>(json['upiId']),
      notes: serializer.fromJson<String?>(json['notes']),
      txnCount: serializer.fromJson<int>(json['txnCount']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'displayName': serializer.toJson<String>(displayName),
      'normalizedKey': serializer.toJson<String>(normalizedKey),
      'categoryId': serializer.toJson<int?>(categoryId),
      'upiId': serializer.toJson<String?>(upiId),
      'notes': serializer.toJson<String?>(notes),
      'txnCount': serializer.toJson<int>(txnCount),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  Merchant copyWith({
    int? id,
    String? displayName,
    String? normalizedKey,
    Value<int?> categoryId = const Value.absent(),
    Value<String?> upiId = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    int? txnCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> uid = const Value.absent(),
  }) => Merchant(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    normalizedKey: normalizedKey ?? this.normalizedKey,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    upiId: upiId.present ? upiId.value : this.upiId,
    notes: notes.present ? notes.value : this.notes,
    txnCount: txnCount ?? this.txnCount,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    uid: uid.present ? uid.value : this.uid,
  );
  Merchant copyWithCompanion(MerchantsCompanion data) {
    return Merchant(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present ? data.displayName.value : this.displayName,
      normalizedKey: data.normalizedKey.present ? data.normalizedKey.value : this.normalizedKey,
      categoryId: data.categoryId.present ? data.categoryId.value : this.categoryId,
      upiId: data.upiId.present ? data.upiId.value : this.upiId,
      notes: data.notes.present ? data.notes.value : this.notes,
      txnCount: data.txnCount.present ? data.txnCount.value : this.txnCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Merchant(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('normalizedKey: $normalizedKey, ')
          ..write('categoryId: $categoryId, ')
          ..write('upiId: $upiId, ')
          ..write('notes: $notes, ')
          ..write('txnCount: $txnCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, displayName, normalizedKey, categoryId, upiId, notes, txnCount, createdAt, updatedAt, uid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Merchant &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.normalizedKey == this.normalizedKey &&
          other.categoryId == this.categoryId &&
          other.upiId == this.upiId &&
          other.notes == this.notes &&
          other.txnCount == this.txnCount &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.uid == this.uid);
}

class MerchantsCompanion extends UpdateCompanion<Merchant> {
  final Value<int> id;
  final Value<String> displayName;
  final Value<String> normalizedKey;
  final Value<int?> categoryId;
  final Value<String?> upiId;
  final Value<String?> notes;
  final Value<int> txnCount;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> uid;
  const MerchantsCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.normalizedKey = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.upiId = const Value.absent(),
    this.notes = const Value.absent(),
    this.txnCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.uid = const Value.absent(),
  });
  MerchantsCompanion.insert({
    this.id = const Value.absent(),
    required String displayName,
    required String normalizedKey,
    this.categoryId = const Value.absent(),
    this.upiId = const Value.absent(),
    this.notes = const Value.absent(),
    this.txnCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.uid = const Value.absent(),
  }) : displayName = Value(displayName),
       normalizedKey = Value(normalizedKey);
  static Insertable<Merchant> custom({
    Expression<int>? id,
    Expression<String>? displayName,
    Expression<String>? normalizedKey,
    Expression<int>? categoryId,
    Expression<String>? upiId,
    Expression<String>? notes,
    Expression<int>? txnCount,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (normalizedKey != null) 'normalized_key': normalizedKey,
      if (categoryId != null) 'category_id': categoryId,
      if (upiId != null) 'upi_id': upiId,
      if (notes != null) 'notes': notes,
      if (txnCount != null) 'txn_count': txnCount,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (uid != null) 'uid': uid,
    });
  }

  MerchantsCompanion copyWith({
    Value<int>? id,
    Value<String>? displayName,
    Value<String>? normalizedKey,
    Value<int?>? categoryId,
    Value<String?>? upiId,
    Value<String?>? notes,
    Value<int>? txnCount,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? uid,
  }) {
    return MerchantsCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      normalizedKey: normalizedKey ?? this.normalizedKey,
      categoryId: categoryId ?? this.categoryId,
      upiId: upiId ?? this.upiId,
      notes: notes ?? this.notes,
      txnCount: txnCount ?? this.txnCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (normalizedKey.present) {
      map['normalized_key'] = Variable<String>(normalizedKey.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (upiId.present) {
      map['upi_id'] = Variable<String>(upiId.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (txnCount.present) {
      map['txn_count'] = Variable<int>(txnCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantsCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('normalizedKey: $normalizedKey, ')
          ..write('categoryId: $categoryId, ')
          ..write('upiId: $upiId, ')
          ..write('notes: $notes, ')
          ..write('txnCount: $txnCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $MerchantAliasesTable extends MerchantAliases with TableInfo<$MerchantAliasesTable, MerchantAlias> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantAliasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _merchantIdMeta = const VerificationMeta('merchantId');
  @override
  late final GeneratedColumn<int> merchantId = GeneratedColumn<int>(
    'merchant_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES merchants (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _aliasMeta = const VerificationMeta('alias');
  @override
  late final GeneratedColumn<String> alias = GeneratedColumn<String>(
    'alias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('auto'),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [id, merchantId, alias, source, uid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchant_aliases';
  @override
  VerificationContext validateIntegrity(Insertable<MerchantAlias> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('merchant_id')) {
      context.handle(_merchantIdMeta, merchantId.isAcceptableOrUnknown(data['merchant_id']!, _merchantIdMeta));
    } else if (isInserting) {
      context.missing(_merchantIdMeta);
    }
    if (data.containsKey('alias')) {
      context.handle(_aliasMeta, alias.isAcceptableOrUnknown(data['alias']!, _aliasMeta));
    } else if (isInserting) {
      context.missing(_aliasMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MerchantAlias map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantAlias(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      merchantId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}merchant_id'])!,
      alias: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}alias'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $MerchantAliasesTable createAlias(String alias) {
    return $MerchantAliasesTable(attachedDatabase, alias);
  }
}

class MerchantAlias extends DataClass implements Insertable<MerchantAlias> {
  final int id;
  final int merchantId;
  final String alias;
  final String source;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const MerchantAlias({
    required this.id,
    required this.merchantId,
    required this.alias,
    required this.source,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['merchant_id'] = Variable<int>(merchantId);
    map['alias'] = Variable<String>(alias);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  MerchantAliasesCompanion toCompanion(bool nullToAbsent) {
    return MerchantAliasesCompanion(
      id: Value(id),
      merchantId: Value(merchantId),
      alias: Value(alias),
      source: Value(source),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory MerchantAlias.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantAlias(
      id: serializer.fromJson<int>(json['id']),
      merchantId: serializer.fromJson<int>(json['merchantId']),
      alias: serializer.fromJson<String>(json['alias']),
      source: serializer.fromJson<String>(json['source']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'merchantId': serializer.toJson<int>(merchantId),
      'alias': serializer.toJson<String>(alias),
      'source': serializer.toJson<String>(source),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  MerchantAlias copyWith({
    int? id,
    int? merchantId,
    String? alias,
    String? source,
    Value<String?> uid = const Value.absent(),
  }) => MerchantAlias(
    id: id ?? this.id,
    merchantId: merchantId ?? this.merchantId,
    alias: alias ?? this.alias,
    source: source ?? this.source,
    uid: uid.present ? uid.value : this.uid,
  );
  MerchantAlias copyWithCompanion(MerchantAliasesCompanion data) {
    return MerchantAlias(
      id: data.id.present ? data.id.value : this.id,
      merchantId: data.merchantId.present ? data.merchantId.value : this.merchantId,
      alias: data.alias.present ? data.alias.value : this.alias,
      source: data.source.present ? data.source.value : this.source,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantAlias(')
          ..write('id: $id, ')
          ..write('merchantId: $merchantId, ')
          ..write('alias: $alias, ')
          ..write('source: $source, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, merchantId, alias, source, uid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantAlias &&
          other.id == this.id &&
          other.merchantId == this.merchantId &&
          other.alias == this.alias &&
          other.source == this.source &&
          other.uid == this.uid);
}

class MerchantAliasesCompanion extends UpdateCompanion<MerchantAlias> {
  final Value<int> id;
  final Value<int> merchantId;
  final Value<String> alias;
  final Value<String> source;
  final Value<String?> uid;
  const MerchantAliasesCompanion({
    this.id = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.alias = const Value.absent(),
    this.source = const Value.absent(),
    this.uid = const Value.absent(),
  });
  MerchantAliasesCompanion.insert({
    this.id = const Value.absent(),
    required int merchantId,
    required String alias,
    this.source = const Value.absent(),
    this.uid = const Value.absent(),
  }) : merchantId = Value(merchantId),
       alias = Value(alias);
  static Insertable<MerchantAlias> custom({
    Expression<int>? id,
    Expression<int>? merchantId,
    Expression<String>? alias,
    Expression<String>? source,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (merchantId != null) 'merchant_id': merchantId,
      if (alias != null) 'alias': alias,
      if (source != null) 'source': source,
      if (uid != null) 'uid': uid,
    });
  }

  MerchantAliasesCompanion copyWith({
    Value<int>? id,
    Value<int>? merchantId,
    Value<String>? alias,
    Value<String>? source,
    Value<String?>? uid,
  }) {
    return MerchantAliasesCompanion(
      id: id ?? this.id,
      merchantId: merchantId ?? this.merchantId,
      alias: alias ?? this.alias,
      source: source ?? this.source,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (merchantId.present) {
      map['merchant_id'] = Variable<int>(merchantId.value);
    }
    if (alias.present) {
      map['alias'] = Variable<String>(alias.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantAliasesCompanion(')
          ..write('id: $id, ')
          ..write('merchantId: $merchantId, ')
          ..write('alias: $alias, ')
          ..write('source: $source, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions with TableInfo<$TransactionsTable, TxnRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES bank_accounts (id) ON DELETE RESTRICT'),
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta('amountPaise');
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    check: () => ComparableExpr(amountPaise).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta('direction');
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _channelMeta = const VerificationMeta('channel');
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('other'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('cleared'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta('occurredAt');
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _merchantIdMeta = const VerificationMeta('merchantId');
  @override
  late final GeneratedColumn<int> merchantId = GeneratedColumn<int>(
    'merchant_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES merchants (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _merchantRawMeta = const VerificationMeta('merchantRaw');
  @override
  late final GeneratedColumn<String> merchantRaw = GeneratedColumn<String>(
    'merchant_raw',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES categories (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _upiIdMeta = const VerificationMeta('upiId');
  @override
  late final GeneratedColumn<String> upiId = GeneratedColumn<String>(
    'upi_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta('reference');
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountSuffixMeta = const VerificationMeta('accountSuffix');
  @override
  late final GeneratedColumn<String> accountSuffix = GeneratedColumn<String>(
    'account_suffix',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _counterpartySuffixMeta = const VerificationMeta('counterpartySuffix');
  @override
  late final GeneratedColumn<String> counterpartySuffix = GeneratedColumn<String>(
    'counterparty_suffix',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bankNameMeta = const VerificationMeta('bankName');
  @override
  late final GeneratedColumn<String> bankName = GeneratedColumn<String>(
    'bank_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta('confidence');
  @override
  late final GeneratedColumn<int> confidence = GeneratedColumn<int>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(100),
  );
  static const VerificationMeta _needsReviewMeta = const VerificationMeta('needsReview');
  @override
  late final GeneratedColumn<bool> needsReview = GeneratedColumn<bool>(
    'needs_review',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("needs_review" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reviewReasonMeta = const VerificationMeta('reviewReason');
  @override
  late final GeneratedColumn<String> reviewReason = GeneratedColumn<String>(
    'review_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isVerifiedMeta = const VerificationMeta('isVerified');
  @override
  late final GeneratedColumn<bool> isVerified = GeneratedColumn<bool>(
    'is_verified',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_verified" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isTransferMeta = const VerificationMeta('isTransfer');
  @override
  late final GeneratedColumn<bool> isTransfer = GeneratedColumn<bool>(
    'is_transfer',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_transfer" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _transferGroupIdMeta = const VerificationMeta('transferGroupId');
  @override
  late final GeneratedColumn<String> transferGroupId = GeneratedColumn<String>(
    'transfer_group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isRefundMeta = const VerificationMeta('isRefund');
  @override
  late final GeneratedColumn<bool> isRefund = GeneratedColumn<bool>(
    'is_refund',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_refund" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _refundOfIdMeta = const VerificationMeta('refundOfId');
  @override
  late final GeneratedColumn<int> refundOfId = GeneratedColumn<int>(
    'refund_of_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _possibleDuplicateOfIdMeta = const VerificationMeta('possibleDuplicateOfId');
  @override
  late final GeneratedColumn<int> possibleDuplicateOfId = GeneratedColumn<int>(
    'possible_duplicate_of_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasSmsSourceMeta = const VerificationMeta('hasSmsSource');
  @override
  late final GeneratedColumn<bool> hasSmsSource = GeneratedColumn<bool>(
    'has_sms_source',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("has_sms_source" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasNotificationSourceMeta = const VerificationMeta('hasNotificationSource');
  @override
  late final GeneratedColumn<bool> hasNotificationSource = GeneratedColumn<bool>(
    'has_notification_source',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("has_notification_source" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _peerTagMeta = const VerificationMeta('peerTag');
  @override
  late final GeneratedColumn<String> peerTag = GeneratedColumn<String>(
    'peer_tag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _peerSharePaiseMeta = const VerificationMeta('peerSharePaise');
  @override
  late final GeneratedColumn<int> peerSharePaise = GeneratedColumn<int>(
    'peer_share_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reimburseTagMeta = const VerificationMeta('reimburseTag');
  @override
  late final GeneratedColumn<String> reimburseTag = GeneratedColumn<String>(
    'reimburse_tag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reimbursePaiseMeta = const VerificationMeta('reimbursePaise');
  @override
  late final GeneratedColumn<int> reimbursePaise = GeneratedColumn<int>(
    'reimburse_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reimbursedByIdMeta = const VerificationMeta('reimbursedById');
  @override
  late final GeneratedColumn<int> reimbursedById = GeneratedColumn<int>(
    'reimbursed_by_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    amountPaise,
    direction,
    channel,
    status,
    source,
    occurredAt,
    merchantId,
    merchantRaw,
    categoryId,
    upiId,
    reference,
    accountSuffix,
    counterpartySuffix,
    bankName,
    note,
    confidence,
    needsReview,
    reviewReason,
    isVerified,
    isTransfer,
    transferGroupId,
    isRefund,
    refundOfId,
    possibleDuplicateOfId,
    hasSmsSource,
    hasNotificationSource,
    createdAt,
    updatedAt,
    peerTag,
    peerSharePaise,
    reimburseTag,
    reimbursePaise,
    reimbursedById,
    uid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(Insertable<TxnRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    }
    if (data.containsKey('amount_paise')) {
      context.handle(_amountPaiseMeta, amountPaise.isAcceptableOrUnknown(data['amount_paise']!, _amountPaiseMeta));
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(_directionMeta, direction.isAcceptableOrUnknown(data['direction']!, _directionMeta));
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('channel')) {
      context.handle(_channelMeta, channel.isAcceptableOrUnknown(data['channel']!, _channelMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(_occurredAtMeta, occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta));
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('merchant_id')) {
      context.handle(_merchantIdMeta, merchantId.isAcceptableOrUnknown(data['merchant_id']!, _merchantIdMeta));
    }
    if (data.containsKey('merchant_raw')) {
      context.handle(_merchantRawMeta, merchantRaw.isAcceptableOrUnknown(data['merchant_raw']!, _merchantRawMeta));
    }
    if (data.containsKey('category_id')) {
      context.handle(_categoryIdMeta, categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('upi_id')) {
      context.handle(_upiIdMeta, upiId.isAcceptableOrUnknown(data['upi_id']!, _upiIdMeta));
    }
    if (data.containsKey('reference')) {
      context.handle(_referenceMeta, reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta));
    }
    if (data.containsKey('account_suffix')) {
      context.handle(
        _accountSuffixMeta,
        accountSuffix.isAcceptableOrUnknown(data['account_suffix']!, _accountSuffixMeta),
      );
    }
    if (data.containsKey('counterparty_suffix')) {
      context.handle(
        _counterpartySuffixMeta,
        counterpartySuffix.isAcceptableOrUnknown(data['counterparty_suffix']!, _counterpartySuffixMeta),
      );
    }
    if (data.containsKey('bank_name')) {
      context.handle(_bankNameMeta, bankName.isAcceptableOrUnknown(data['bank_name']!, _bankNameMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('confidence')) {
      context.handle(_confidenceMeta, confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta));
    }
    if (data.containsKey('needs_review')) {
      context.handle(_needsReviewMeta, needsReview.isAcceptableOrUnknown(data['needs_review']!, _needsReviewMeta));
    }
    if (data.containsKey('review_reason')) {
      context.handle(_reviewReasonMeta, reviewReason.isAcceptableOrUnknown(data['review_reason']!, _reviewReasonMeta));
    }
    if (data.containsKey('is_verified')) {
      context.handle(_isVerifiedMeta, isVerified.isAcceptableOrUnknown(data['is_verified']!, _isVerifiedMeta));
    }
    if (data.containsKey('is_transfer')) {
      context.handle(_isTransferMeta, isTransfer.isAcceptableOrUnknown(data['is_transfer']!, _isTransferMeta));
    }
    if (data.containsKey('transfer_group_id')) {
      context.handle(
        _transferGroupIdMeta,
        transferGroupId.isAcceptableOrUnknown(data['transfer_group_id']!, _transferGroupIdMeta),
      );
    }
    if (data.containsKey('is_refund')) {
      context.handle(_isRefundMeta, isRefund.isAcceptableOrUnknown(data['is_refund']!, _isRefundMeta));
    }
    if (data.containsKey('refund_of_id')) {
      context.handle(_refundOfIdMeta, refundOfId.isAcceptableOrUnknown(data['refund_of_id']!, _refundOfIdMeta));
    }
    if (data.containsKey('possible_duplicate_of_id')) {
      context.handle(
        _possibleDuplicateOfIdMeta,
        possibleDuplicateOfId.isAcceptableOrUnknown(data['possible_duplicate_of_id']!, _possibleDuplicateOfIdMeta),
      );
    }
    if (data.containsKey('has_sms_source')) {
      context.handle(_hasSmsSourceMeta, hasSmsSource.isAcceptableOrUnknown(data['has_sms_source']!, _hasSmsSourceMeta));
    }
    if (data.containsKey('has_notification_source')) {
      context.handle(
        _hasNotificationSourceMeta,
        hasNotificationSource.isAcceptableOrUnknown(data['has_notification_source']!, _hasNotificationSourceMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('peer_tag')) {
      context.handle(_peerTagMeta, peerTag.isAcceptableOrUnknown(data['peer_tag']!, _peerTagMeta));
    }
    if (data.containsKey('peer_share_paise')) {
      context.handle(
        _peerSharePaiseMeta,
        peerSharePaise.isAcceptableOrUnknown(data['peer_share_paise']!, _peerSharePaiseMeta),
      );
    }
    if (data.containsKey('reimburse_tag')) {
      context.handle(_reimburseTagMeta, reimburseTag.isAcceptableOrUnknown(data['reimburse_tag']!, _reimburseTagMeta));
    }
    if (data.containsKey('reimburse_paise')) {
      context.handle(
        _reimbursePaiseMeta,
        reimbursePaise.isAcceptableOrUnknown(data['reimburse_paise']!, _reimbursePaiseMeta),
      );
    }
    if (data.containsKey('reimbursed_by_id')) {
      context.handle(
        _reimbursedByIdMeta,
        reimbursedById.isAcceptableOrUnknown(data['reimbursed_by_id']!, _reimbursedByIdMeta),
      );
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TxnRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TxnRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}account_id']),
      amountPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}amount_paise'])!,
      direction: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}direction'])!,
      channel: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}channel'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      occurredAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}occurred_at'])!,
      merchantId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}merchant_id']),
      merchantRaw: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}merchant_raw']),
      categoryId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}category_id']),
      upiId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}upi_id']),
      reference: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reference']),
      accountSuffix: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_suffix']),
      counterpartySuffix: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterparty_suffix'],
      ),
      bankName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}bank_name']),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      confidence: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}confidence'])!,
      needsReview: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}needs_review'])!,
      reviewReason: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}review_reason']),
      isVerified: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_verified'])!,
      isTransfer: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_transfer'])!,
      transferGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_group_id'],
      ),
      isRefund: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_refund'])!,
      refundOfId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}refund_of_id']),
      possibleDuplicateOfId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}possible_duplicate_of_id'],
      ),
      hasSmsSource: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}has_sms_source'])!,
      hasNotificationSource: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_notification_source'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      peerTag: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}peer_tag']),
      peerSharePaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}peer_share_paise'])!,
      reimburseTag: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reimburse_tag']),
      reimbursePaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reimburse_paise'])!,
      reimbursedById: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reimbursed_by_id']),
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class TxnRow extends DataClass implements Insertable<TxnRow> {
  final int id;
  final int? accountId;
  final int amountPaise;
  final String direction;
  final String channel;
  final String status;
  final String source;
  final DateTime occurredAt;
  final int? merchantId;
  final String? merchantRaw;
  final int? categoryId;
  final String? upiId;
  final String? reference;
  final String? accountSuffix;
  final String? counterpartySuffix;
  final String? bankName;
  final String? note;
  final int confidence;
  final bool needsReview;
  final String? reviewReason;
  final bool isVerified;
  final bool isTransfer;
  final String? transferGroupId;
  final bool isRefund;
  final int? refundOfId;
  final int? possibleDuplicateOfId;
  final bool hasSmsSource;
  final bool hasNotificationSource;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? peerTag;

  /// Part of the amount that belongs to someone else (lent, split share,
  /// repayment). Excluded from income/expense totals.
  final int peerSharePaise;
  final String? reimburseTag;

  /// claim: part still expected or covered; received: part that paid claims.
  /// Excluded from income/expense totals (the extra over the claims stays income).
  final int reimbursePaise;

  /// claim: id of the incoming payment that paid it back (null = still waiting).
  final int? reimbursedById;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const TxnRow({
    required this.id,
    this.accountId,
    required this.amountPaise,
    required this.direction,
    required this.channel,
    required this.status,
    required this.source,
    required this.occurredAt,
    this.merchantId,
    this.merchantRaw,
    this.categoryId,
    this.upiId,
    this.reference,
    this.accountSuffix,
    this.counterpartySuffix,
    this.bankName,
    this.note,
    required this.confidence,
    required this.needsReview,
    this.reviewReason,
    required this.isVerified,
    required this.isTransfer,
    this.transferGroupId,
    required this.isRefund,
    this.refundOfId,
    this.possibleDuplicateOfId,
    required this.hasSmsSource,
    required this.hasNotificationSource,
    required this.createdAt,
    required this.updatedAt,
    this.peerTag,
    required this.peerSharePaise,
    this.reimburseTag,
    required this.reimbursePaise,
    this.reimbursedById,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<int>(accountId);
    }
    map['amount_paise'] = Variable<int>(amountPaise);
    map['direction'] = Variable<String>(direction);
    map['channel'] = Variable<String>(channel);
    map['status'] = Variable<String>(status);
    map['source'] = Variable<String>(source);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    if (!nullToAbsent || merchantId != null) {
      map['merchant_id'] = Variable<int>(merchantId);
    }
    if (!nullToAbsent || merchantRaw != null) {
      map['merchant_raw'] = Variable<String>(merchantRaw);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    if (!nullToAbsent || upiId != null) {
      map['upi_id'] = Variable<String>(upiId);
    }
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    if (!nullToAbsent || accountSuffix != null) {
      map['account_suffix'] = Variable<String>(accountSuffix);
    }
    if (!nullToAbsent || counterpartySuffix != null) {
      map['counterparty_suffix'] = Variable<String>(counterpartySuffix);
    }
    if (!nullToAbsent || bankName != null) {
      map['bank_name'] = Variable<String>(bankName);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['confidence'] = Variable<int>(confidence);
    map['needs_review'] = Variable<bool>(needsReview);
    if (!nullToAbsent || reviewReason != null) {
      map['review_reason'] = Variable<String>(reviewReason);
    }
    map['is_verified'] = Variable<bool>(isVerified);
    map['is_transfer'] = Variable<bool>(isTransfer);
    if (!nullToAbsent || transferGroupId != null) {
      map['transfer_group_id'] = Variable<String>(transferGroupId);
    }
    map['is_refund'] = Variable<bool>(isRefund);
    if (!nullToAbsent || refundOfId != null) {
      map['refund_of_id'] = Variable<int>(refundOfId);
    }
    if (!nullToAbsent || possibleDuplicateOfId != null) {
      map['possible_duplicate_of_id'] = Variable<int>(possibleDuplicateOfId);
    }
    map['has_sms_source'] = Variable<bool>(hasSmsSource);
    map['has_notification_source'] = Variable<bool>(hasNotificationSource);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || peerTag != null) {
      map['peer_tag'] = Variable<String>(peerTag);
    }
    map['peer_share_paise'] = Variable<int>(peerSharePaise);
    if (!nullToAbsent || reimburseTag != null) {
      map['reimburse_tag'] = Variable<String>(reimburseTag);
    }
    map['reimburse_paise'] = Variable<int>(reimbursePaise);
    if (!nullToAbsent || reimbursedById != null) {
      map['reimbursed_by_id'] = Variable<int>(reimbursedById);
    }
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      accountId: accountId == null && nullToAbsent ? const Value.absent() : Value(accountId),
      amountPaise: Value(amountPaise),
      direction: Value(direction),
      channel: Value(channel),
      status: Value(status),
      source: Value(source),
      occurredAt: Value(occurredAt),
      merchantId: merchantId == null && nullToAbsent ? const Value.absent() : Value(merchantId),
      merchantRaw: merchantRaw == null && nullToAbsent ? const Value.absent() : Value(merchantRaw),
      categoryId: categoryId == null && nullToAbsent ? const Value.absent() : Value(categoryId),
      upiId: upiId == null && nullToAbsent ? const Value.absent() : Value(upiId),
      reference: reference == null && nullToAbsent ? const Value.absent() : Value(reference),
      accountSuffix: accountSuffix == null && nullToAbsent ? const Value.absent() : Value(accountSuffix),
      counterpartySuffix: counterpartySuffix == null && nullToAbsent ? const Value.absent() : Value(counterpartySuffix),
      bankName: bankName == null && nullToAbsent ? const Value.absent() : Value(bankName),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      confidence: Value(confidence),
      needsReview: Value(needsReview),
      reviewReason: reviewReason == null && nullToAbsent ? const Value.absent() : Value(reviewReason),
      isVerified: Value(isVerified),
      isTransfer: Value(isTransfer),
      transferGroupId: transferGroupId == null && nullToAbsent ? const Value.absent() : Value(transferGroupId),
      isRefund: Value(isRefund),
      refundOfId: refundOfId == null && nullToAbsent ? const Value.absent() : Value(refundOfId),
      possibleDuplicateOfId: possibleDuplicateOfId == null && nullToAbsent
          ? const Value.absent()
          : Value(possibleDuplicateOfId),
      hasSmsSource: Value(hasSmsSource),
      hasNotificationSource: Value(hasNotificationSource),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      peerTag: peerTag == null && nullToAbsent ? const Value.absent() : Value(peerTag),
      peerSharePaise: Value(peerSharePaise),
      reimburseTag: reimburseTag == null && nullToAbsent ? const Value.absent() : Value(reimburseTag),
      reimbursePaise: Value(reimbursePaise),
      reimbursedById: reimbursedById == null && nullToAbsent ? const Value.absent() : Value(reimbursedById),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory TxnRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TxnRow(
      id: serializer.fromJson<int>(json['id']),
      accountId: serializer.fromJson<int?>(json['accountId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      direction: serializer.fromJson<String>(json['direction']),
      channel: serializer.fromJson<String>(json['channel']),
      status: serializer.fromJson<String>(json['status']),
      source: serializer.fromJson<String>(json['source']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      merchantId: serializer.fromJson<int?>(json['merchantId']),
      merchantRaw: serializer.fromJson<String?>(json['merchantRaw']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      upiId: serializer.fromJson<String?>(json['upiId']),
      reference: serializer.fromJson<String?>(json['reference']),
      accountSuffix: serializer.fromJson<String?>(json['accountSuffix']),
      counterpartySuffix: serializer.fromJson<String?>(json['counterpartySuffix']),
      bankName: serializer.fromJson<String?>(json['bankName']),
      note: serializer.fromJson<String?>(json['note']),
      confidence: serializer.fromJson<int>(json['confidence']),
      needsReview: serializer.fromJson<bool>(json['needsReview']),
      reviewReason: serializer.fromJson<String?>(json['reviewReason']),
      isVerified: serializer.fromJson<bool>(json['isVerified']),
      isTransfer: serializer.fromJson<bool>(json['isTransfer']),
      transferGroupId: serializer.fromJson<String?>(json['transferGroupId']),
      isRefund: serializer.fromJson<bool>(json['isRefund']),
      refundOfId: serializer.fromJson<int?>(json['refundOfId']),
      possibleDuplicateOfId: serializer.fromJson<int?>(json['possibleDuplicateOfId']),
      hasSmsSource: serializer.fromJson<bool>(json['hasSmsSource']),
      hasNotificationSource: serializer.fromJson<bool>(json['hasNotificationSource']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      peerTag: serializer.fromJson<String?>(json['peerTag']),
      peerSharePaise: serializer.fromJson<int>(json['peerSharePaise']),
      reimburseTag: serializer.fromJson<String?>(json['reimburseTag']),
      reimbursePaise: serializer.fromJson<int>(json['reimbursePaise']),
      reimbursedById: serializer.fromJson<int?>(json['reimbursedById']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'accountId': serializer.toJson<int?>(accountId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'direction': serializer.toJson<String>(direction),
      'channel': serializer.toJson<String>(channel),
      'status': serializer.toJson<String>(status),
      'source': serializer.toJson<String>(source),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'merchantId': serializer.toJson<int?>(merchantId),
      'merchantRaw': serializer.toJson<String?>(merchantRaw),
      'categoryId': serializer.toJson<int?>(categoryId),
      'upiId': serializer.toJson<String?>(upiId),
      'reference': serializer.toJson<String?>(reference),
      'accountSuffix': serializer.toJson<String?>(accountSuffix),
      'counterpartySuffix': serializer.toJson<String?>(counterpartySuffix),
      'bankName': serializer.toJson<String?>(bankName),
      'note': serializer.toJson<String?>(note),
      'confidence': serializer.toJson<int>(confidence),
      'needsReview': serializer.toJson<bool>(needsReview),
      'reviewReason': serializer.toJson<String?>(reviewReason),
      'isVerified': serializer.toJson<bool>(isVerified),
      'isTransfer': serializer.toJson<bool>(isTransfer),
      'transferGroupId': serializer.toJson<String?>(transferGroupId),
      'isRefund': serializer.toJson<bool>(isRefund),
      'refundOfId': serializer.toJson<int?>(refundOfId),
      'possibleDuplicateOfId': serializer.toJson<int?>(possibleDuplicateOfId),
      'hasSmsSource': serializer.toJson<bool>(hasSmsSource),
      'hasNotificationSource': serializer.toJson<bool>(hasNotificationSource),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'peerTag': serializer.toJson<String?>(peerTag),
      'peerSharePaise': serializer.toJson<int>(peerSharePaise),
      'reimburseTag': serializer.toJson<String?>(reimburseTag),
      'reimbursePaise': serializer.toJson<int>(reimbursePaise),
      'reimbursedById': serializer.toJson<int?>(reimbursedById),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  TxnRow copyWith({
    int? id,
    Value<int?> accountId = const Value.absent(),
    int? amountPaise,
    String? direction,
    String? channel,
    String? status,
    String? source,
    DateTime? occurredAt,
    Value<int?> merchantId = const Value.absent(),
    Value<String?> merchantRaw = const Value.absent(),
    Value<int?> categoryId = const Value.absent(),
    Value<String?> upiId = const Value.absent(),
    Value<String?> reference = const Value.absent(),
    Value<String?> accountSuffix = const Value.absent(),
    Value<String?> counterpartySuffix = const Value.absent(),
    Value<String?> bankName = const Value.absent(),
    Value<String?> note = const Value.absent(),
    int? confidence,
    bool? needsReview,
    Value<String?> reviewReason = const Value.absent(),
    bool? isVerified,
    bool? isTransfer,
    Value<String?> transferGroupId = const Value.absent(),
    bool? isRefund,
    Value<int?> refundOfId = const Value.absent(),
    Value<int?> possibleDuplicateOfId = const Value.absent(),
    bool? hasSmsSource,
    bool? hasNotificationSource,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> peerTag = const Value.absent(),
    int? peerSharePaise,
    Value<String?> reimburseTag = const Value.absent(),
    int? reimbursePaise,
    Value<int?> reimbursedById = const Value.absent(),
    Value<String?> uid = const Value.absent(),
  }) => TxnRow(
    id: id ?? this.id,
    accountId: accountId.present ? accountId.value : this.accountId,
    amountPaise: amountPaise ?? this.amountPaise,
    direction: direction ?? this.direction,
    channel: channel ?? this.channel,
    status: status ?? this.status,
    source: source ?? this.source,
    occurredAt: occurredAt ?? this.occurredAt,
    merchantId: merchantId.present ? merchantId.value : this.merchantId,
    merchantRaw: merchantRaw.present ? merchantRaw.value : this.merchantRaw,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    upiId: upiId.present ? upiId.value : this.upiId,
    reference: reference.present ? reference.value : this.reference,
    accountSuffix: accountSuffix.present ? accountSuffix.value : this.accountSuffix,
    counterpartySuffix: counterpartySuffix.present ? counterpartySuffix.value : this.counterpartySuffix,
    bankName: bankName.present ? bankName.value : this.bankName,
    note: note.present ? note.value : this.note,
    confidence: confidence ?? this.confidence,
    needsReview: needsReview ?? this.needsReview,
    reviewReason: reviewReason.present ? reviewReason.value : this.reviewReason,
    isVerified: isVerified ?? this.isVerified,
    isTransfer: isTransfer ?? this.isTransfer,
    transferGroupId: transferGroupId.present ? transferGroupId.value : this.transferGroupId,
    isRefund: isRefund ?? this.isRefund,
    refundOfId: refundOfId.present ? refundOfId.value : this.refundOfId,
    possibleDuplicateOfId: possibleDuplicateOfId.present ? possibleDuplicateOfId.value : this.possibleDuplicateOfId,
    hasSmsSource: hasSmsSource ?? this.hasSmsSource,
    hasNotificationSource: hasNotificationSource ?? this.hasNotificationSource,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    peerTag: peerTag.present ? peerTag.value : this.peerTag,
    peerSharePaise: peerSharePaise ?? this.peerSharePaise,
    reimburseTag: reimburseTag.present ? reimburseTag.value : this.reimburseTag,
    reimbursePaise: reimbursePaise ?? this.reimbursePaise,
    reimbursedById: reimbursedById.present ? reimbursedById.value : this.reimbursedById,
    uid: uid.present ? uid.value : this.uid,
  );
  TxnRow copyWithCompanion(TransactionsCompanion data) {
    return TxnRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amountPaise: data.amountPaise.present ? data.amountPaise.value : this.amountPaise,
      direction: data.direction.present ? data.direction.value : this.direction,
      channel: data.channel.present ? data.channel.value : this.channel,
      status: data.status.present ? data.status.value : this.status,
      source: data.source.present ? data.source.value : this.source,
      occurredAt: data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      merchantId: data.merchantId.present ? data.merchantId.value : this.merchantId,
      merchantRaw: data.merchantRaw.present ? data.merchantRaw.value : this.merchantRaw,
      categoryId: data.categoryId.present ? data.categoryId.value : this.categoryId,
      upiId: data.upiId.present ? data.upiId.value : this.upiId,
      reference: data.reference.present ? data.reference.value : this.reference,
      accountSuffix: data.accountSuffix.present ? data.accountSuffix.value : this.accountSuffix,
      counterpartySuffix: data.counterpartySuffix.present ? data.counterpartySuffix.value : this.counterpartySuffix,
      bankName: data.bankName.present ? data.bankName.value : this.bankName,
      note: data.note.present ? data.note.value : this.note,
      confidence: data.confidence.present ? data.confidence.value : this.confidence,
      needsReview: data.needsReview.present ? data.needsReview.value : this.needsReview,
      reviewReason: data.reviewReason.present ? data.reviewReason.value : this.reviewReason,
      isVerified: data.isVerified.present ? data.isVerified.value : this.isVerified,
      isTransfer: data.isTransfer.present ? data.isTransfer.value : this.isTransfer,
      transferGroupId: data.transferGroupId.present ? data.transferGroupId.value : this.transferGroupId,
      isRefund: data.isRefund.present ? data.isRefund.value : this.isRefund,
      refundOfId: data.refundOfId.present ? data.refundOfId.value : this.refundOfId,
      possibleDuplicateOfId: data.possibleDuplicateOfId.present
          ? data.possibleDuplicateOfId.value
          : this.possibleDuplicateOfId,
      hasSmsSource: data.hasSmsSource.present ? data.hasSmsSource.value : this.hasSmsSource,
      hasNotificationSource: data.hasNotificationSource.present
          ? data.hasNotificationSource.value
          : this.hasNotificationSource,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      peerTag: data.peerTag.present ? data.peerTag.value : this.peerTag,
      peerSharePaise: data.peerSharePaise.present ? data.peerSharePaise.value : this.peerSharePaise,
      reimburseTag: data.reimburseTag.present ? data.reimburseTag.value : this.reimburseTag,
      reimbursePaise: data.reimbursePaise.present ? data.reimbursePaise.value : this.reimbursePaise,
      reimbursedById: data.reimbursedById.present ? data.reimbursedById.value : this.reimbursedById,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TxnRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('direction: $direction, ')
          ..write('channel: $channel, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('merchantId: $merchantId, ')
          ..write('merchantRaw: $merchantRaw, ')
          ..write('categoryId: $categoryId, ')
          ..write('upiId: $upiId, ')
          ..write('reference: $reference, ')
          ..write('accountSuffix: $accountSuffix, ')
          ..write('counterpartySuffix: $counterpartySuffix, ')
          ..write('bankName: $bankName, ')
          ..write('note: $note, ')
          ..write('confidence: $confidence, ')
          ..write('needsReview: $needsReview, ')
          ..write('reviewReason: $reviewReason, ')
          ..write('isVerified: $isVerified, ')
          ..write('isTransfer: $isTransfer, ')
          ..write('transferGroupId: $transferGroupId, ')
          ..write('isRefund: $isRefund, ')
          ..write('refundOfId: $refundOfId, ')
          ..write('possibleDuplicateOfId: $possibleDuplicateOfId, ')
          ..write('hasSmsSource: $hasSmsSource, ')
          ..write('hasNotificationSource: $hasNotificationSource, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('peerTag: $peerTag, ')
          ..write('peerSharePaise: $peerSharePaise, ')
          ..write('reimburseTag: $reimburseTag, ')
          ..write('reimbursePaise: $reimbursePaise, ')
          ..write('reimbursedById: $reimbursedById, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    accountId,
    amountPaise,
    direction,
    channel,
    status,
    source,
    occurredAt,
    merchantId,
    merchantRaw,
    categoryId,
    upiId,
    reference,
    accountSuffix,
    counterpartySuffix,
    bankName,
    note,
    confidence,
    needsReview,
    reviewReason,
    isVerified,
    isTransfer,
    transferGroupId,
    isRefund,
    refundOfId,
    possibleDuplicateOfId,
    hasSmsSource,
    hasNotificationSource,
    createdAt,
    updatedAt,
    peerTag,
    peerSharePaise,
    reimburseTag,
    reimbursePaise,
    reimbursedById,
    uid,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TxnRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.amountPaise == this.amountPaise &&
          other.direction == this.direction &&
          other.channel == this.channel &&
          other.status == this.status &&
          other.source == this.source &&
          other.occurredAt == this.occurredAt &&
          other.merchantId == this.merchantId &&
          other.merchantRaw == this.merchantRaw &&
          other.categoryId == this.categoryId &&
          other.upiId == this.upiId &&
          other.reference == this.reference &&
          other.accountSuffix == this.accountSuffix &&
          other.counterpartySuffix == this.counterpartySuffix &&
          other.bankName == this.bankName &&
          other.note == this.note &&
          other.confidence == this.confidence &&
          other.needsReview == this.needsReview &&
          other.reviewReason == this.reviewReason &&
          other.isVerified == this.isVerified &&
          other.isTransfer == this.isTransfer &&
          other.transferGroupId == this.transferGroupId &&
          other.isRefund == this.isRefund &&
          other.refundOfId == this.refundOfId &&
          other.possibleDuplicateOfId == this.possibleDuplicateOfId &&
          other.hasSmsSource == this.hasSmsSource &&
          other.hasNotificationSource == this.hasNotificationSource &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.peerTag == this.peerTag &&
          other.peerSharePaise == this.peerSharePaise &&
          other.reimburseTag == this.reimburseTag &&
          other.reimbursePaise == this.reimbursePaise &&
          other.reimbursedById == this.reimbursedById &&
          other.uid == this.uid);
}

class TransactionsCompanion extends UpdateCompanion<TxnRow> {
  final Value<int> id;
  final Value<int?> accountId;
  final Value<int> amountPaise;
  final Value<String> direction;
  final Value<String> channel;
  final Value<String> status;
  final Value<String> source;
  final Value<DateTime> occurredAt;
  final Value<int?> merchantId;
  final Value<String?> merchantRaw;
  final Value<int?> categoryId;
  final Value<String?> upiId;
  final Value<String?> reference;
  final Value<String?> accountSuffix;
  final Value<String?> counterpartySuffix;
  final Value<String?> bankName;
  final Value<String?> note;
  final Value<int> confidence;
  final Value<bool> needsReview;
  final Value<String?> reviewReason;
  final Value<bool> isVerified;
  final Value<bool> isTransfer;
  final Value<String?> transferGroupId;
  final Value<bool> isRefund;
  final Value<int?> refundOfId;
  final Value<int?> possibleDuplicateOfId;
  final Value<bool> hasSmsSource;
  final Value<bool> hasNotificationSource;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> peerTag;
  final Value<int> peerSharePaise;
  final Value<String?> reimburseTag;
  final Value<int> reimbursePaise;
  final Value<int?> reimbursedById;
  final Value<String?> uid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.direction = const Value.absent(),
    this.channel = const Value.absent(),
    this.status = const Value.absent(),
    this.source = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.merchantRaw = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.upiId = const Value.absent(),
    this.reference = const Value.absent(),
    this.accountSuffix = const Value.absent(),
    this.counterpartySuffix = const Value.absent(),
    this.bankName = const Value.absent(),
    this.note = const Value.absent(),
    this.confidence = const Value.absent(),
    this.needsReview = const Value.absent(),
    this.reviewReason = const Value.absent(),
    this.isVerified = const Value.absent(),
    this.isTransfer = const Value.absent(),
    this.transferGroupId = const Value.absent(),
    this.isRefund = const Value.absent(),
    this.refundOfId = const Value.absent(),
    this.possibleDuplicateOfId = const Value.absent(),
    this.hasSmsSource = const Value.absent(),
    this.hasNotificationSource = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.peerTag = const Value.absent(),
    this.peerSharePaise = const Value.absent(),
    this.reimburseTag = const Value.absent(),
    this.reimbursePaise = const Value.absent(),
    this.reimbursedById = const Value.absent(),
    this.uid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    required int amountPaise,
    required String direction,
    this.channel = const Value.absent(),
    this.status = const Value.absent(),
    required String source,
    required DateTime occurredAt,
    this.merchantId = const Value.absent(),
    this.merchantRaw = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.upiId = const Value.absent(),
    this.reference = const Value.absent(),
    this.accountSuffix = const Value.absent(),
    this.counterpartySuffix = const Value.absent(),
    this.bankName = const Value.absent(),
    this.note = const Value.absent(),
    this.confidence = const Value.absent(),
    this.needsReview = const Value.absent(),
    this.reviewReason = const Value.absent(),
    this.isVerified = const Value.absent(),
    this.isTransfer = const Value.absent(),
    this.transferGroupId = const Value.absent(),
    this.isRefund = const Value.absent(),
    this.refundOfId = const Value.absent(),
    this.possibleDuplicateOfId = const Value.absent(),
    this.hasSmsSource = const Value.absent(),
    this.hasNotificationSource = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.peerTag = const Value.absent(),
    this.peerSharePaise = const Value.absent(),
    this.reimburseTag = const Value.absent(),
    this.reimbursePaise = const Value.absent(),
    this.reimbursedById = const Value.absent(),
    this.uid = const Value.absent(),
  }) : amountPaise = Value(amountPaise),
       direction = Value(direction),
       source = Value(source),
       occurredAt = Value(occurredAt);
  static Insertable<TxnRow> custom({
    Expression<int>? id,
    Expression<int>? accountId,
    Expression<int>? amountPaise,
    Expression<String>? direction,
    Expression<String>? channel,
    Expression<String>? status,
    Expression<String>? source,
    Expression<DateTime>? occurredAt,
    Expression<int>? merchantId,
    Expression<String>? merchantRaw,
    Expression<int>? categoryId,
    Expression<String>? upiId,
    Expression<String>? reference,
    Expression<String>? accountSuffix,
    Expression<String>? counterpartySuffix,
    Expression<String>? bankName,
    Expression<String>? note,
    Expression<int>? confidence,
    Expression<bool>? needsReview,
    Expression<String>? reviewReason,
    Expression<bool>? isVerified,
    Expression<bool>? isTransfer,
    Expression<String>? transferGroupId,
    Expression<bool>? isRefund,
    Expression<int>? refundOfId,
    Expression<int>? possibleDuplicateOfId,
    Expression<bool>? hasSmsSource,
    Expression<bool>? hasNotificationSource,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? peerTag,
    Expression<int>? peerSharePaise,
    Expression<String>? reimburseTag,
    Expression<int>? reimbursePaise,
    Expression<int>? reimbursedById,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (direction != null) 'direction': direction,
      if (channel != null) 'channel': channel,
      if (status != null) 'status': status,
      if (source != null) 'source': source,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (merchantId != null) 'merchant_id': merchantId,
      if (merchantRaw != null) 'merchant_raw': merchantRaw,
      if (categoryId != null) 'category_id': categoryId,
      if (upiId != null) 'upi_id': upiId,
      if (reference != null) 'reference': reference,
      if (accountSuffix != null) 'account_suffix': accountSuffix,
      if (counterpartySuffix != null) 'counterparty_suffix': counterpartySuffix,
      if (bankName != null) 'bank_name': bankName,
      if (note != null) 'note': note,
      if (confidence != null) 'confidence': confidence,
      if (needsReview != null) 'needs_review': needsReview,
      if (reviewReason != null) 'review_reason': reviewReason,
      if (isVerified != null) 'is_verified': isVerified,
      if (isTransfer != null) 'is_transfer': isTransfer,
      if (transferGroupId != null) 'transfer_group_id': transferGroupId,
      if (isRefund != null) 'is_refund': isRefund,
      if (refundOfId != null) 'refund_of_id': refundOfId,
      if (possibleDuplicateOfId != null) 'possible_duplicate_of_id': possibleDuplicateOfId,
      if (hasSmsSource != null) 'has_sms_source': hasSmsSource,
      if (hasNotificationSource != null) 'has_notification_source': hasNotificationSource,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (peerTag != null) 'peer_tag': peerTag,
      if (peerSharePaise != null) 'peer_share_paise': peerSharePaise,
      if (reimburseTag != null) 'reimburse_tag': reimburseTag,
      if (reimbursePaise != null) 'reimburse_paise': reimbursePaise,
      if (reimbursedById != null) 'reimbursed_by_id': reimbursedById,
      if (uid != null) 'uid': uid,
    });
  }

  TransactionsCompanion copyWith({
    Value<int>? id,
    Value<int?>? accountId,
    Value<int>? amountPaise,
    Value<String>? direction,
    Value<String>? channel,
    Value<String>? status,
    Value<String>? source,
    Value<DateTime>? occurredAt,
    Value<int?>? merchantId,
    Value<String?>? merchantRaw,
    Value<int?>? categoryId,
    Value<String?>? upiId,
    Value<String?>? reference,
    Value<String?>? accountSuffix,
    Value<String?>? counterpartySuffix,
    Value<String?>? bankName,
    Value<String?>? note,
    Value<int>? confidence,
    Value<bool>? needsReview,
    Value<String?>? reviewReason,
    Value<bool>? isVerified,
    Value<bool>? isTransfer,
    Value<String?>? transferGroupId,
    Value<bool>? isRefund,
    Value<int?>? refundOfId,
    Value<int?>? possibleDuplicateOfId,
    Value<bool>? hasSmsSource,
    Value<bool>? hasNotificationSource,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? peerTag,
    Value<int>? peerSharePaise,
    Value<String?>? reimburseTag,
    Value<int>? reimbursePaise,
    Value<int?>? reimbursedById,
    Value<String?>? uid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      amountPaise: amountPaise ?? this.amountPaise,
      direction: direction ?? this.direction,
      channel: channel ?? this.channel,
      status: status ?? this.status,
      source: source ?? this.source,
      occurredAt: occurredAt ?? this.occurredAt,
      merchantId: merchantId ?? this.merchantId,
      merchantRaw: merchantRaw ?? this.merchantRaw,
      categoryId: categoryId ?? this.categoryId,
      upiId: upiId ?? this.upiId,
      reference: reference ?? this.reference,
      accountSuffix: accountSuffix ?? this.accountSuffix,
      counterpartySuffix: counterpartySuffix ?? this.counterpartySuffix,
      bankName: bankName ?? this.bankName,
      note: note ?? this.note,
      confidence: confidence ?? this.confidence,
      needsReview: needsReview ?? this.needsReview,
      reviewReason: reviewReason ?? this.reviewReason,
      isVerified: isVerified ?? this.isVerified,
      isTransfer: isTransfer ?? this.isTransfer,
      transferGroupId: transferGroupId ?? this.transferGroupId,
      isRefund: isRefund ?? this.isRefund,
      refundOfId: refundOfId ?? this.refundOfId,
      possibleDuplicateOfId: possibleDuplicateOfId ?? this.possibleDuplicateOfId,
      hasSmsSource: hasSmsSource ?? this.hasSmsSource,
      hasNotificationSource: hasNotificationSource ?? this.hasNotificationSource,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      peerTag: peerTag ?? this.peerTag,
      peerSharePaise: peerSharePaise ?? this.peerSharePaise,
      reimburseTag: reimburseTag ?? this.reimburseTag,
      reimbursePaise: reimbursePaise ?? this.reimbursePaise,
      reimbursedById: reimbursedById ?? this.reimbursedById,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (merchantId.present) {
      map['merchant_id'] = Variable<int>(merchantId.value);
    }
    if (merchantRaw.present) {
      map['merchant_raw'] = Variable<String>(merchantRaw.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (upiId.present) {
      map['upi_id'] = Variable<String>(upiId.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (accountSuffix.present) {
      map['account_suffix'] = Variable<String>(accountSuffix.value);
    }
    if (counterpartySuffix.present) {
      map['counterparty_suffix'] = Variable<String>(counterpartySuffix.value);
    }
    if (bankName.present) {
      map['bank_name'] = Variable<String>(bankName.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<int>(confidence.value);
    }
    if (needsReview.present) {
      map['needs_review'] = Variable<bool>(needsReview.value);
    }
    if (reviewReason.present) {
      map['review_reason'] = Variable<String>(reviewReason.value);
    }
    if (isVerified.present) {
      map['is_verified'] = Variable<bool>(isVerified.value);
    }
    if (isTransfer.present) {
      map['is_transfer'] = Variable<bool>(isTransfer.value);
    }
    if (transferGroupId.present) {
      map['transfer_group_id'] = Variable<String>(transferGroupId.value);
    }
    if (isRefund.present) {
      map['is_refund'] = Variable<bool>(isRefund.value);
    }
    if (refundOfId.present) {
      map['refund_of_id'] = Variable<int>(refundOfId.value);
    }
    if (possibleDuplicateOfId.present) {
      map['possible_duplicate_of_id'] = Variable<int>(possibleDuplicateOfId.value);
    }
    if (hasSmsSource.present) {
      map['has_sms_source'] = Variable<bool>(hasSmsSource.value);
    }
    if (hasNotificationSource.present) {
      map['has_notification_source'] = Variable<bool>(hasNotificationSource.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (peerTag.present) {
      map['peer_tag'] = Variable<String>(peerTag.value);
    }
    if (peerSharePaise.present) {
      map['peer_share_paise'] = Variable<int>(peerSharePaise.value);
    }
    if (reimburseTag.present) {
      map['reimburse_tag'] = Variable<String>(reimburseTag.value);
    }
    if (reimbursePaise.present) {
      map['reimburse_paise'] = Variable<int>(reimbursePaise.value);
    }
    if (reimbursedById.present) {
      map['reimbursed_by_id'] = Variable<int>(reimbursedById.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('direction: $direction, ')
          ..write('channel: $channel, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('merchantId: $merchantId, ')
          ..write('merchantRaw: $merchantRaw, ')
          ..write('categoryId: $categoryId, ')
          ..write('upiId: $upiId, ')
          ..write('reference: $reference, ')
          ..write('accountSuffix: $accountSuffix, ')
          ..write('counterpartySuffix: $counterpartySuffix, ')
          ..write('bankName: $bankName, ')
          ..write('note: $note, ')
          ..write('confidence: $confidence, ')
          ..write('needsReview: $needsReview, ')
          ..write('reviewReason: $reviewReason, ')
          ..write('isVerified: $isVerified, ')
          ..write('isTransfer: $isTransfer, ')
          ..write('transferGroupId: $transferGroupId, ')
          ..write('isRefund: $isRefund, ')
          ..write('refundOfId: $refundOfId, ')
          ..write('possibleDuplicateOfId: $possibleDuplicateOfId, ')
          ..write('hasSmsSource: $hasSmsSource, ')
          ..write('hasNotificationSource: $hasNotificationSource, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('peerTag: $peerTag, ')
          ..write('peerSharePaise: $peerSharePaise, ')
          ..write('reimburseTag: $reimburseTag, ')
          ..write('reimbursePaise: $reimbursePaise, ')
          ..write('reimbursedById: $reimbursedById, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $TransactionSplitsTable extends TransactionSplits with TableInfo<$TransactionSplitsTable, TxnSplit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionSplitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES transactions (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES categories (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta('amountPaise');
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    check: () => ComparableExpr(amountPaise).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [id, transactionId, categoryId, amountPaise, note, uid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_splits';
  @override
  VerificationContext validateIntegrity(Insertable<TxnSplit> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(data['transaction_id']!, _transactionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(_categoryIdMeta, categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('amount_paise')) {
      context.handle(_amountPaiseMeta, amountPaise.isAcceptableOrUnknown(data['amount_paise']!, _amountPaiseMeta));
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TxnSplit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TxnSplit(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      transactionId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}transaction_id'])!,
      categoryId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}category_id']),
      amountPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}amount_paise'])!,
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $TransactionSplitsTable createAlias(String alias) {
    return $TransactionSplitsTable(attachedDatabase, alias);
  }
}

class TxnSplit extends DataClass implements Insertable<TxnSplit> {
  final int id;
  final int transactionId;
  final int? categoryId;
  final int amountPaise;
  final String? note;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const TxnSplit({
    required this.id,
    required this.transactionId,
    this.categoryId,
    required this.amountPaise,
    this.note,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['transaction_id'] = Variable<int>(transactionId);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    map['amount_paise'] = Variable<int>(amountPaise);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  TransactionSplitsCompanion toCompanion(bool nullToAbsent) {
    return TransactionSplitsCompanion(
      id: Value(id),
      transactionId: Value(transactionId),
      categoryId: categoryId == null && nullToAbsent ? const Value.absent() : Value(categoryId),
      amountPaise: Value(amountPaise),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory TxnSplit.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TxnSplit(
      id: serializer.fromJson<int>(json['id']),
      transactionId: serializer.fromJson<int>(json['transactionId']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      note: serializer.fromJson<String?>(json['note']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'transactionId': serializer.toJson<int>(transactionId),
      'categoryId': serializer.toJson<int?>(categoryId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'note': serializer.toJson<String?>(note),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  TxnSplit copyWith({
    int? id,
    int? transactionId,
    Value<int?> categoryId = const Value.absent(),
    int? amountPaise,
    Value<String?> note = const Value.absent(),
    Value<String?> uid = const Value.absent(),
  }) => TxnSplit(
    id: id ?? this.id,
    transactionId: transactionId ?? this.transactionId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    amountPaise: amountPaise ?? this.amountPaise,
    note: note.present ? note.value : this.note,
    uid: uid.present ? uid.value : this.uid,
  );
  TxnSplit copyWithCompanion(TransactionSplitsCompanion data) {
    return TxnSplit(
      id: data.id.present ? data.id.value : this.id,
      transactionId: data.transactionId.present ? data.transactionId.value : this.transactionId,
      categoryId: data.categoryId.present ? data.categoryId.value : this.categoryId,
      amountPaise: data.amountPaise.present ? data.amountPaise.value : this.amountPaise,
      note: data.note.present ? data.note.value : this.note,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TxnSplit(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('note: $note, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, transactionId, categoryId, amountPaise, note, uid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TxnSplit &&
          other.id == this.id &&
          other.transactionId == this.transactionId &&
          other.categoryId == this.categoryId &&
          other.amountPaise == this.amountPaise &&
          other.note == this.note &&
          other.uid == this.uid);
}

class TransactionSplitsCompanion extends UpdateCompanion<TxnSplit> {
  final Value<int> id;
  final Value<int> transactionId;
  final Value<int?> categoryId;
  final Value<int> amountPaise;
  final Value<String?> note;
  final Value<String?> uid;
  const TransactionSplitsCompanion({
    this.id = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.note = const Value.absent(),
    this.uid = const Value.absent(),
  });
  TransactionSplitsCompanion.insert({
    this.id = const Value.absent(),
    required int transactionId,
    this.categoryId = const Value.absent(),
    required int amountPaise,
    this.note = const Value.absent(),
    this.uid = const Value.absent(),
  }) : transactionId = Value(transactionId),
       amountPaise = Value(amountPaise);
  static Insertable<TxnSplit> custom({
    Expression<int>? id,
    Expression<int>? transactionId,
    Expression<int>? categoryId,
    Expression<int>? amountPaise,
    Expression<String>? note,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      if (categoryId != null) 'category_id': categoryId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (note != null) 'note': note,
      if (uid != null) 'uid': uid,
    });
  }

  TransactionSplitsCompanion copyWith({
    Value<int>? id,
    Value<int>? transactionId,
    Value<int?>? categoryId,
    Value<int>? amountPaise,
    Value<String?>? note,
    Value<String?>? uid,
  }) {
    return TransactionSplitsCompanion(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      categoryId: categoryId ?? this.categoryId,
      amountPaise: amountPaise ?? this.amountPaise,
      note: note ?? this.note,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSplitsCompanion(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('note: $note, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $KhataContactsTable extends KhataContacts with TableInfo<$KhataContactsTable, KhataContact> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KhataContactsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 80),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, phone, note, isArchived, createdAt, uid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'khata_contacts';
  @override
  VerificationContext validateIntegrity(Insertable<KhataContact> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(_phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(_isArchivedMeta, isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KhataContact map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KhataContact(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      phone: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}phone']),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      isArchived: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $KhataContactsTable createAlias(String alias) {
    return $KhataContactsTable(attachedDatabase, alias);
  }
}

class KhataContact extends DataClass implements Insertable<KhataContact> {
  final int id;
  final String name;
  final String? phone;
  final String? note;
  final bool isArchived;
  final DateTime createdAt;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const KhataContact({
    required this.id,
    required this.name,
    this.phone,
    this.note,
    required this.isArchived,
    required this.createdAt,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  KhataContactsCompanion toCompanion(bool nullToAbsent) {
    return KhataContactsCompanion(
      id: Value(id),
      name: Value(name),
      phone: phone == null && nullToAbsent ? const Value.absent() : Value(phone),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory KhataContact.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KhataContact(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String?>(json['phone']),
      note: serializer.fromJson<String?>(json['note']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String?>(phone),
      'note': serializer.toJson<String?>(note),
      'isArchived': serializer.toJson<bool>(isArchived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  KhataContact copyWith({
    int? id,
    String? name,
    Value<String?> phone = const Value.absent(),
    Value<String?> note = const Value.absent(),
    bool? isArchived,
    DateTime? createdAt,
    Value<String?> uid = const Value.absent(),
  }) => KhataContact(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone.present ? phone.value : this.phone,
    note: note.present ? note.value : this.note,
    isArchived: isArchived ?? this.isArchived,
    createdAt: createdAt ?? this.createdAt,
    uid: uid.present ? uid.value : this.uid,
  );
  KhataContact copyWithCompanion(KhataContactsCompanion data) {
    return KhataContact(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      note: data.note.present ? data.note.value : this.note,
      isArchived: data.isArchived.present ? data.isArchived.value : this.isArchived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KhataContact(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('note: $note, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, phone, note, isArchived, createdAt, uid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KhataContact &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.note == this.note &&
          other.isArchived == this.isArchived &&
          other.createdAt == this.createdAt &&
          other.uid == this.uid);
}

class KhataContactsCompanion extends UpdateCompanion<KhataContact> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> phone;
  final Value<String?> note;
  final Value<bool> isArchived;
  final Value<DateTime> createdAt;
  final Value<String?> uid;
  const KhataContactsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.note = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.uid = const Value.absent(),
  });
  KhataContactsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.phone = const Value.absent(),
    this.note = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.uid = const Value.absent(),
  }) : name = Value(name);
  static Insertable<KhataContact> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? note,
    Expression<bool>? isArchived,
    Expression<DateTime>? createdAt,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (note != null) 'note': note,
      if (isArchived != null) 'is_archived': isArchived,
      if (createdAt != null) 'created_at': createdAt,
      if (uid != null) 'uid': uid,
    });
  }

  KhataContactsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? phone,
    Value<String?>? note,
    Value<bool>? isArchived,
    Value<DateTime>? createdAt,
    Value<String?>? uid,
  }) {
    return KhataContactsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      note: note ?? this.note,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KhataContactsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('note: $note, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $KhataEntriesTable extends KhataEntries with TableInfo<$KhataEntriesTable, KhataEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KhataEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _contactIdMeta = const VerificationMeta('contactId');
  @override
  late final GeneratedColumn<int> contactId = GeneratedColumn<int>(
    'contact_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES khata_contacts (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _directionMeta = const VerificationMeta('direction');
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta('amountPaise');
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    check: () => ComparableExpr(amountPaise).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta('occurredAt');
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta('dueDate');
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _linkedTransactionIdMeta = const VerificationMeta('linkedTransactionId');
  @override
  late final GeneratedColumn<int> linkedTransactionId = GeneratedColumn<int>(
    'linked_transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES transactions (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _isOpeningMeta = const VerificationMeta('isOpening');
  @override
  late final GeneratedColumn<bool> isOpening = GeneratedColumn<bool>(
    'is_opening',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_opening" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    contactId,
    direction,
    amountPaise,
    occurredAt,
    dueDate,
    note,
    linkedTransactionId,
    createdAt,
    updatedAt,
    isOpening,
    uid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'khata_entries';
  @override
  VerificationContext validateIntegrity(Insertable<KhataEntry> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contact_id')) {
      context.handle(_contactIdMeta, contactId.isAcceptableOrUnknown(data['contact_id']!, _contactIdMeta));
    } else if (isInserting) {
      context.missing(_contactIdMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(_directionMeta, direction.isAcceptableOrUnknown(data['direction']!, _directionMeta));
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(_amountPaiseMeta, amountPaise.isAcceptableOrUnknown(data['amount_paise']!, _amountPaiseMeta));
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(_occurredAtMeta, occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta));
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(_dueDateMeta, dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('linked_transaction_id')) {
      context.handle(
        _linkedTransactionIdMeta,
        linkedTransactionId.isAcceptableOrUnknown(data['linked_transaction_id']!, _linkedTransactionIdMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('is_opening')) {
      context.handle(_isOpeningMeta, isOpening.isAcceptableOrUnknown(data['is_opening']!, _isOpeningMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KhataEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KhataEntry(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contactId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}contact_id'])!,
      direction: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}direction'])!,
      amountPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}amount_paise'])!,
      occurredAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}occurred_at'])!,
      dueDate: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}due_date']),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      linkedTransactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}linked_transaction_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      isOpening: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_opening'])!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $KhataEntriesTable createAlias(String alias) {
    return $KhataEntriesTable(attachedDatabase, alias);
  }
}

class KhataEntry extends DataClass implements Insertable<KhataEntry> {
  final int id;
  final int contactId;
  final String direction;
  final int amountPaise;
  final DateTime occurredAt;
  final DateTime? dueDate;
  final String? note;
  final int? linkedTransactionId;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Added in schema v5: old khata brought in at the start (opening balance).
  /// Always listed before everything recorded in the app, whatever its date.
  final bool isOpening;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const KhataEntry({
    required this.id,
    required this.contactId,
    required this.direction,
    required this.amountPaise,
    required this.occurredAt,
    this.dueDate,
    this.note,
    this.linkedTransactionId,
    required this.createdAt,
    required this.updatedAt,
    required this.isOpening,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contact_id'] = Variable<int>(contactId);
    map['direction'] = Variable<String>(direction);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || linkedTransactionId != null) {
      map['linked_transaction_id'] = Variable<int>(linkedTransactionId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_opening'] = Variable<bool>(isOpening);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  KhataEntriesCompanion toCompanion(bool nullToAbsent) {
    return KhataEntriesCompanion(
      id: Value(id),
      contactId: Value(contactId),
      direction: Value(direction),
      amountPaise: Value(amountPaise),
      occurredAt: Value(occurredAt),
      dueDate: dueDate == null && nullToAbsent ? const Value.absent() : Value(dueDate),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      linkedTransactionId: linkedTransactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedTransactionId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      isOpening: Value(isOpening),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory KhataEntry.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KhataEntry(
      id: serializer.fromJson<int>(json['id']),
      contactId: serializer.fromJson<int>(json['contactId']),
      direction: serializer.fromJson<String>(json['direction']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      note: serializer.fromJson<String?>(json['note']),
      linkedTransactionId: serializer.fromJson<int?>(json['linkedTransactionId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isOpening: serializer.fromJson<bool>(json['isOpening']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contactId': serializer.toJson<int>(contactId),
      'direction': serializer.toJson<String>(direction),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'note': serializer.toJson<String?>(note),
      'linkedTransactionId': serializer.toJson<int?>(linkedTransactionId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isOpening': serializer.toJson<bool>(isOpening),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  KhataEntry copyWith({
    int? id,
    int? contactId,
    String? direction,
    int? amountPaise,
    DateTime? occurredAt,
    Value<DateTime?> dueDate = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<int?> linkedTransactionId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isOpening,
    Value<String?> uid = const Value.absent(),
  }) => KhataEntry(
    id: id ?? this.id,
    contactId: contactId ?? this.contactId,
    direction: direction ?? this.direction,
    amountPaise: amountPaise ?? this.amountPaise,
    occurredAt: occurredAt ?? this.occurredAt,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    note: note.present ? note.value : this.note,
    linkedTransactionId: linkedTransactionId.present ? linkedTransactionId.value : this.linkedTransactionId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isOpening: isOpening ?? this.isOpening,
    uid: uid.present ? uid.value : this.uid,
  );
  KhataEntry copyWithCompanion(KhataEntriesCompanion data) {
    return KhataEntry(
      id: data.id.present ? data.id.value : this.id,
      contactId: data.contactId.present ? data.contactId.value : this.contactId,
      direction: data.direction.present ? data.direction.value : this.direction,
      amountPaise: data.amountPaise.present ? data.amountPaise.value : this.amountPaise,
      occurredAt: data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      note: data.note.present ? data.note.value : this.note,
      linkedTransactionId: data.linkedTransactionId.present ? data.linkedTransactionId.value : this.linkedTransactionId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isOpening: data.isOpening.present ? data.isOpening.value : this.isOpening,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KhataEntry(')
          ..write('id: $id, ')
          ..write('contactId: $contactId, ')
          ..write('direction: $direction, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('dueDate: $dueDate, ')
          ..write('note: $note, ')
          ..write('linkedTransactionId: $linkedTransactionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isOpening: $isOpening, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    contactId,
    direction,
    amountPaise,
    occurredAt,
    dueDate,
    note,
    linkedTransactionId,
    createdAt,
    updatedAt,
    isOpening,
    uid,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KhataEntry &&
          other.id == this.id &&
          other.contactId == this.contactId &&
          other.direction == this.direction &&
          other.amountPaise == this.amountPaise &&
          other.occurredAt == this.occurredAt &&
          other.dueDate == this.dueDate &&
          other.note == this.note &&
          other.linkedTransactionId == this.linkedTransactionId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.isOpening == this.isOpening &&
          other.uid == this.uid);
}

class KhataEntriesCompanion extends UpdateCompanion<KhataEntry> {
  final Value<int> id;
  final Value<int> contactId;
  final Value<String> direction;
  final Value<int> amountPaise;
  final Value<DateTime> occurredAt;
  final Value<DateTime?> dueDate;
  final Value<String?> note;
  final Value<int?> linkedTransactionId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<bool> isOpening;
  final Value<String?> uid;
  const KhataEntriesCompanion({
    this.id = const Value.absent(),
    this.contactId = const Value.absent(),
    this.direction = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.note = const Value.absent(),
    this.linkedTransactionId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isOpening = const Value.absent(),
    this.uid = const Value.absent(),
  });
  KhataEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int contactId,
    required String direction,
    required int amountPaise,
    required DateTime occurredAt,
    this.dueDate = const Value.absent(),
    this.note = const Value.absent(),
    this.linkedTransactionId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isOpening = const Value.absent(),
    this.uid = const Value.absent(),
  }) : contactId = Value(contactId),
       direction = Value(direction),
       amountPaise = Value(amountPaise),
       occurredAt = Value(occurredAt);
  static Insertable<KhataEntry> custom({
    Expression<int>? id,
    Expression<int>? contactId,
    Expression<String>? direction,
    Expression<int>? amountPaise,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? dueDate,
    Expression<String>? note,
    Expression<int>? linkedTransactionId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isOpening,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contactId != null) 'contact_id': contactId,
      if (direction != null) 'direction': direction,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (dueDate != null) 'due_date': dueDate,
      if (note != null) 'note': note,
      if (linkedTransactionId != null) 'linked_transaction_id': linkedTransactionId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isOpening != null) 'is_opening': isOpening,
      if (uid != null) 'uid': uid,
    });
  }

  KhataEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? contactId,
    Value<String>? direction,
    Value<int>? amountPaise,
    Value<DateTime>? occurredAt,
    Value<DateTime?>? dueDate,
    Value<String?>? note,
    Value<int?>? linkedTransactionId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<bool>? isOpening,
    Value<String?>? uid,
  }) {
    return KhataEntriesCompanion(
      id: id ?? this.id,
      contactId: contactId ?? this.contactId,
      direction: direction ?? this.direction,
      amountPaise: amountPaise ?? this.amountPaise,
      occurredAt: occurredAt ?? this.occurredAt,
      dueDate: dueDate ?? this.dueDate,
      note: note ?? this.note,
      linkedTransactionId: linkedTransactionId ?? this.linkedTransactionId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isOpening: isOpening ?? this.isOpening,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contactId.present) {
      map['contact_id'] = Variable<int>(contactId.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (linkedTransactionId.present) {
      map['linked_transaction_id'] = Variable<int>(linkedTransactionId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isOpening.present) {
      map['is_opening'] = Variable<bool>(isOpening.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KhataEntriesCompanion(')
          ..write('id: $id, ')
          ..write('contactId: $contactId, ')
          ..write('direction: $direction, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('dueDate: $dueDate, ')
          ..write('note: $note, ')
          ..write('linkedTransactionId: $linkedTransactionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isOpening: $isOpening, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $KhataAdjustmentsTable extends KhataAdjustments with TableInfo<$KhataAdjustmentsTable, KhataAdjustment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KhataAdjustmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _contactIdMeta = const VerificationMeta('contactId');
  @override
  late final GeneratedColumn<int> contactId = GeneratedColumn<int>(
    'contact_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES khata_contacts (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta('entryId');
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
    'entry_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES khata_entries (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deltaPaiseMeta = const VerificationMeta('deltaPaise');
  @override
  late final GeneratedColumn<int> deltaPaise = GeneratedColumn<int>(
    'delta_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _reversedAtMeta = const VerificationMeta('reversedAt');
  @override
  late final GeneratedColumn<DateTime> reversedAt = GeneratedColumn<DateTime>(
    'reversed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    contactId,
    entryId,
    type,
    label,
    deltaPaise,
    note,
    isActive,
    createdAt,
    updatedAt,
    reversedAt,
    uid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'khata_adjustments';
  @override
  VerificationContext validateIntegrity(Insertable<KhataAdjustment> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contact_id')) {
      context.handle(_contactIdMeta, contactId.isAcceptableOrUnknown(data['contact_id']!, _contactIdMeta));
    } else if (isInserting) {
      context.missing(_contactIdMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(_entryIdMeta, entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta));
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('label')) {
      context.handle(_labelMeta, label.isAcceptableOrUnknown(data['label']!, _labelMeta));
    }
    if (data.containsKey('delta_paise')) {
      context.handle(_deltaPaiseMeta, deltaPaise.isAcceptableOrUnknown(data['delta_paise']!, _deltaPaiseMeta));
    } else if (isInserting) {
      context.missing(_deltaPaiseMeta);
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta, isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('reversed_at')) {
      context.handle(_reversedAtMeta, reversedAt.isAcceptableOrUnknown(data['reversed_at']!, _reversedAtMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KhataAdjustment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KhataAdjustment(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contactId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}contact_id'])!,
      entryId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}entry_id']),
      type: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      label: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}label']),
      deltaPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}delta_paise'])!,
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      isActive: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      reversedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}reversed_at']),
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $KhataAdjustmentsTable createAlias(String alias) {
    return $KhataAdjustmentsTable(attachedDatabase, alias);
  }
}

class KhataAdjustment extends DataClass implements Insertable<KhataAdjustment> {
  final int id;
  final int contactId;
  final int? entryId;
  final String type;
  final String? label;
  final int deltaPaise;
  final String? note;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? reversedAt;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const KhataAdjustment({
    required this.id,
    required this.contactId,
    this.entryId,
    required this.type,
    this.label,
    required this.deltaPaise,
    this.note,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.reversedAt,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contact_id'] = Variable<int>(contactId);
    if (!nullToAbsent || entryId != null) {
      map['entry_id'] = Variable<int>(entryId);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    map['delta_paise'] = Variable<int>(deltaPaise);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['is_active'] = Variable<bool>(isActive);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || reversedAt != null) {
      map['reversed_at'] = Variable<DateTime>(reversedAt);
    }
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  KhataAdjustmentsCompanion toCompanion(bool nullToAbsent) {
    return KhataAdjustmentsCompanion(
      id: Value(id),
      contactId: Value(contactId),
      entryId: entryId == null && nullToAbsent ? const Value.absent() : Value(entryId),
      type: Value(type),
      label: label == null && nullToAbsent ? const Value.absent() : Value(label),
      deltaPaise: Value(deltaPaise),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      reversedAt: reversedAt == null && nullToAbsent ? const Value.absent() : Value(reversedAt),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory KhataAdjustment.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KhataAdjustment(
      id: serializer.fromJson<int>(json['id']),
      contactId: serializer.fromJson<int>(json['contactId']),
      entryId: serializer.fromJson<int?>(json['entryId']),
      type: serializer.fromJson<String>(json['type']),
      label: serializer.fromJson<String?>(json['label']),
      deltaPaise: serializer.fromJson<int>(json['deltaPaise']),
      note: serializer.fromJson<String?>(json['note']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      reversedAt: serializer.fromJson<DateTime?>(json['reversedAt']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contactId': serializer.toJson<int>(contactId),
      'entryId': serializer.toJson<int?>(entryId),
      'type': serializer.toJson<String>(type),
      'label': serializer.toJson<String?>(label),
      'deltaPaise': serializer.toJson<int>(deltaPaise),
      'note': serializer.toJson<String?>(note),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'reversedAt': serializer.toJson<DateTime?>(reversedAt),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  KhataAdjustment copyWith({
    int? id,
    int? contactId,
    Value<int?> entryId = const Value.absent(),
    String? type,
    Value<String?> label = const Value.absent(),
    int? deltaPaise,
    Value<String?> note = const Value.absent(),
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> reversedAt = const Value.absent(),
    Value<String?> uid = const Value.absent(),
  }) => KhataAdjustment(
    id: id ?? this.id,
    contactId: contactId ?? this.contactId,
    entryId: entryId.present ? entryId.value : this.entryId,
    type: type ?? this.type,
    label: label.present ? label.value : this.label,
    deltaPaise: deltaPaise ?? this.deltaPaise,
    note: note.present ? note.value : this.note,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    reversedAt: reversedAt.present ? reversedAt.value : this.reversedAt,
    uid: uid.present ? uid.value : this.uid,
  );
  KhataAdjustment copyWithCompanion(KhataAdjustmentsCompanion data) {
    return KhataAdjustment(
      id: data.id.present ? data.id.value : this.id,
      contactId: data.contactId.present ? data.contactId.value : this.contactId,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      type: data.type.present ? data.type.value : this.type,
      label: data.label.present ? data.label.value : this.label,
      deltaPaise: data.deltaPaise.present ? data.deltaPaise.value : this.deltaPaise,
      note: data.note.present ? data.note.value : this.note,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      reversedAt: data.reversedAt.present ? data.reversedAt.value : this.reversedAt,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KhataAdjustment(')
          ..write('id: $id, ')
          ..write('contactId: $contactId, ')
          ..write('entryId: $entryId, ')
          ..write('type: $type, ')
          ..write('label: $label, ')
          ..write('deltaPaise: $deltaPaise, ')
          ..write('note: $note, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('reversedAt: $reversedAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    contactId,
    entryId,
    type,
    label,
    deltaPaise,
    note,
    isActive,
    createdAt,
    updatedAt,
    reversedAt,
    uid,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KhataAdjustment &&
          other.id == this.id &&
          other.contactId == this.contactId &&
          other.entryId == this.entryId &&
          other.type == this.type &&
          other.label == this.label &&
          other.deltaPaise == this.deltaPaise &&
          other.note == this.note &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.reversedAt == this.reversedAt &&
          other.uid == this.uid);
}

class KhataAdjustmentsCompanion extends UpdateCompanion<KhataAdjustment> {
  final Value<int> id;
  final Value<int> contactId;
  final Value<int?> entryId;
  final Value<String> type;
  final Value<String?> label;
  final Value<int> deltaPaise;
  final Value<String?> note;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> reversedAt;
  final Value<String?> uid;
  const KhataAdjustmentsCompanion({
    this.id = const Value.absent(),
    this.contactId = const Value.absent(),
    this.entryId = const Value.absent(),
    this.type = const Value.absent(),
    this.label = const Value.absent(),
    this.deltaPaise = const Value.absent(),
    this.note = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.reversedAt = const Value.absent(),
    this.uid = const Value.absent(),
  });
  KhataAdjustmentsCompanion.insert({
    this.id = const Value.absent(),
    required int contactId,
    this.entryId = const Value.absent(),
    required String type,
    this.label = const Value.absent(),
    required int deltaPaise,
    this.note = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.reversedAt = const Value.absent(),
    this.uid = const Value.absent(),
  }) : contactId = Value(contactId),
       type = Value(type),
       deltaPaise = Value(deltaPaise);
  static Insertable<KhataAdjustment> custom({
    Expression<int>? id,
    Expression<int>? contactId,
    Expression<int>? entryId,
    Expression<String>? type,
    Expression<String>? label,
    Expression<int>? deltaPaise,
    Expression<String>? note,
    Expression<bool>? isActive,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? reversedAt,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contactId != null) 'contact_id': contactId,
      if (entryId != null) 'entry_id': entryId,
      if (type != null) 'type': type,
      if (label != null) 'label': label,
      if (deltaPaise != null) 'delta_paise': deltaPaise,
      if (note != null) 'note': note,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (reversedAt != null) 'reversed_at': reversedAt,
      if (uid != null) 'uid': uid,
    });
  }

  KhataAdjustmentsCompanion copyWith({
    Value<int>? id,
    Value<int>? contactId,
    Value<int?>? entryId,
    Value<String>? type,
    Value<String?>? label,
    Value<int>? deltaPaise,
    Value<String?>? note,
    Value<bool>? isActive,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? reversedAt,
    Value<String?>? uid,
  }) {
    return KhataAdjustmentsCompanion(
      id: id ?? this.id,
      contactId: contactId ?? this.contactId,
      entryId: entryId ?? this.entryId,
      type: type ?? this.type,
      label: label ?? this.label,
      deltaPaise: deltaPaise ?? this.deltaPaise,
      note: note ?? this.note,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reversedAt: reversedAt ?? this.reversedAt,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contactId.present) {
      map['contact_id'] = Variable<int>(contactId.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (deltaPaise.present) {
      map['delta_paise'] = Variable<int>(deltaPaise.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (reversedAt.present) {
      map['reversed_at'] = Variable<DateTime>(reversedAt.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KhataAdjustmentsCompanion(')
          ..write('id: $id, ')
          ..write('contactId: $contactId, ')
          ..write('entryId: $entryId, ')
          ..write('type: $type, ')
          ..write('label: $label, ')
          ..write('deltaPaise: $deltaPaise, ')
          ..write('note: $note, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('reversedAt: $reversedAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $SettlementsTable extends Settlements with TableInfo<$SettlementsTable, Settlement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettlementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _contactIdMeta = const VerificationMeta('contactId');
  @override
  late final GeneratedColumn<int> contactId = GeneratedColumn<int>(
    'contact_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES khata_contacts (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta('entryId');
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
    'entry_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES khata_entries (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta('amountPaise');
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta('direction');
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _balanceBeforePaiseMeta = const VerificationMeta('balanceBeforePaise');
  @override
  late final GeneratedColumn<int> balanceBeforePaise = GeneratedColumn<int>(
    'balance_before_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _balanceAfterPaiseMeta = const VerificationMeta('balanceAfterPaise');
  @override
  late final GeneratedColumn<int> balanceAfterPaise = GeneratedColumn<int>(
    'balance_after_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _settledAtMeta = const VerificationMeta('settledAt');
  @override
  late final GeneratedColumn<DateTime> settledAt = GeneratedColumn<DateTime>(
    'settled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    contactId,
    entryId,
    amountPaise,
    direction,
    balanceBeforePaise,
    balanceAfterPaise,
    settledAt,
    note,
    uid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settlements';
  @override
  VerificationContext validateIntegrity(Insertable<Settlement> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contact_id')) {
      context.handle(_contactIdMeta, contactId.isAcceptableOrUnknown(data['contact_id']!, _contactIdMeta));
    } else if (isInserting) {
      context.missing(_contactIdMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(_entryIdMeta, entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta));
    }
    if (data.containsKey('amount_paise')) {
      context.handle(_amountPaiseMeta, amountPaise.isAcceptableOrUnknown(data['amount_paise']!, _amountPaiseMeta));
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(_directionMeta, direction.isAcceptableOrUnknown(data['direction']!, _directionMeta));
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('balance_before_paise')) {
      context.handle(
        _balanceBeforePaiseMeta,
        balanceBeforePaise.isAcceptableOrUnknown(data['balance_before_paise']!, _balanceBeforePaiseMeta),
      );
    } else if (isInserting) {
      context.missing(_balanceBeforePaiseMeta);
    }
    if (data.containsKey('balance_after_paise')) {
      context.handle(
        _balanceAfterPaiseMeta,
        balanceAfterPaise.isAcceptableOrUnknown(data['balance_after_paise']!, _balanceAfterPaiseMeta),
      );
    } else if (isInserting) {
      context.missing(_balanceAfterPaiseMeta);
    }
    if (data.containsKey('settled_at')) {
      context.handle(_settledAtMeta, settledAt.isAcceptableOrUnknown(data['settled_at']!, _settledAtMeta));
    } else if (isInserting) {
      context.missing(_settledAtMeta);
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Settlement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Settlement(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contactId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}contact_id'])!,
      entryId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}entry_id']),
      amountPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}amount_paise'])!,
      direction: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}direction'])!,
      balanceBeforePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_before_paise'],
      )!,
      balanceAfterPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_after_paise'],
      )!,
      settledAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}settled_at'])!,
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $SettlementsTable createAlias(String alias) {
    return $SettlementsTable(attachedDatabase, alias);
  }
}

class Settlement extends DataClass implements Insertable<Settlement> {
  final int id;
  final int contactId;
  final int? entryId;
  final int amountPaise;
  final String direction;
  final int balanceBeforePaise;
  final int balanceAfterPaise;
  final DateTime settledAt;
  final String? note;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const Settlement({
    required this.id,
    required this.contactId,
    this.entryId,
    required this.amountPaise,
    required this.direction,
    required this.balanceBeforePaise,
    required this.balanceAfterPaise,
    required this.settledAt,
    this.note,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contact_id'] = Variable<int>(contactId);
    if (!nullToAbsent || entryId != null) {
      map['entry_id'] = Variable<int>(entryId);
    }
    map['amount_paise'] = Variable<int>(amountPaise);
    map['direction'] = Variable<String>(direction);
    map['balance_before_paise'] = Variable<int>(balanceBeforePaise);
    map['balance_after_paise'] = Variable<int>(balanceAfterPaise);
    map['settled_at'] = Variable<DateTime>(settledAt);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  SettlementsCompanion toCompanion(bool nullToAbsent) {
    return SettlementsCompanion(
      id: Value(id),
      contactId: Value(contactId),
      entryId: entryId == null && nullToAbsent ? const Value.absent() : Value(entryId),
      amountPaise: Value(amountPaise),
      direction: Value(direction),
      balanceBeforePaise: Value(balanceBeforePaise),
      balanceAfterPaise: Value(balanceAfterPaise),
      settledAt: Value(settledAt),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory Settlement.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Settlement(
      id: serializer.fromJson<int>(json['id']),
      contactId: serializer.fromJson<int>(json['contactId']),
      entryId: serializer.fromJson<int?>(json['entryId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      direction: serializer.fromJson<String>(json['direction']),
      balanceBeforePaise: serializer.fromJson<int>(json['balanceBeforePaise']),
      balanceAfterPaise: serializer.fromJson<int>(json['balanceAfterPaise']),
      settledAt: serializer.fromJson<DateTime>(json['settledAt']),
      note: serializer.fromJson<String?>(json['note']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contactId': serializer.toJson<int>(contactId),
      'entryId': serializer.toJson<int?>(entryId),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'direction': serializer.toJson<String>(direction),
      'balanceBeforePaise': serializer.toJson<int>(balanceBeforePaise),
      'balanceAfterPaise': serializer.toJson<int>(balanceAfterPaise),
      'settledAt': serializer.toJson<DateTime>(settledAt),
      'note': serializer.toJson<String?>(note),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  Settlement copyWith({
    int? id,
    int? contactId,
    Value<int?> entryId = const Value.absent(),
    int? amountPaise,
    String? direction,
    int? balanceBeforePaise,
    int? balanceAfterPaise,
    DateTime? settledAt,
    Value<String?> note = const Value.absent(),
    Value<String?> uid = const Value.absent(),
  }) => Settlement(
    id: id ?? this.id,
    contactId: contactId ?? this.contactId,
    entryId: entryId.present ? entryId.value : this.entryId,
    amountPaise: amountPaise ?? this.amountPaise,
    direction: direction ?? this.direction,
    balanceBeforePaise: balanceBeforePaise ?? this.balanceBeforePaise,
    balanceAfterPaise: balanceAfterPaise ?? this.balanceAfterPaise,
    settledAt: settledAt ?? this.settledAt,
    note: note.present ? note.value : this.note,
    uid: uid.present ? uid.value : this.uid,
  );
  Settlement copyWithCompanion(SettlementsCompanion data) {
    return Settlement(
      id: data.id.present ? data.id.value : this.id,
      contactId: data.contactId.present ? data.contactId.value : this.contactId,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      amountPaise: data.amountPaise.present ? data.amountPaise.value : this.amountPaise,
      direction: data.direction.present ? data.direction.value : this.direction,
      balanceBeforePaise: data.balanceBeforePaise.present ? data.balanceBeforePaise.value : this.balanceBeforePaise,
      balanceAfterPaise: data.balanceAfterPaise.present ? data.balanceAfterPaise.value : this.balanceAfterPaise,
      settledAt: data.settledAt.present ? data.settledAt.value : this.settledAt,
      note: data.note.present ? data.note.value : this.note,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Settlement(')
          ..write('id: $id, ')
          ..write('contactId: $contactId, ')
          ..write('entryId: $entryId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('direction: $direction, ')
          ..write('balanceBeforePaise: $balanceBeforePaise, ')
          ..write('balanceAfterPaise: $balanceAfterPaise, ')
          ..write('settledAt: $settledAt, ')
          ..write('note: $note, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    contactId,
    entryId,
    amountPaise,
    direction,
    balanceBeforePaise,
    balanceAfterPaise,
    settledAt,
    note,
    uid,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Settlement &&
          other.id == this.id &&
          other.contactId == this.contactId &&
          other.entryId == this.entryId &&
          other.amountPaise == this.amountPaise &&
          other.direction == this.direction &&
          other.balanceBeforePaise == this.balanceBeforePaise &&
          other.balanceAfterPaise == this.balanceAfterPaise &&
          other.settledAt == this.settledAt &&
          other.note == this.note &&
          other.uid == this.uid);
}

class SettlementsCompanion extends UpdateCompanion<Settlement> {
  final Value<int> id;
  final Value<int> contactId;
  final Value<int?> entryId;
  final Value<int> amountPaise;
  final Value<String> direction;
  final Value<int> balanceBeforePaise;
  final Value<int> balanceAfterPaise;
  final Value<DateTime> settledAt;
  final Value<String?> note;
  final Value<String?> uid;
  const SettlementsCompanion({
    this.id = const Value.absent(),
    this.contactId = const Value.absent(),
    this.entryId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.direction = const Value.absent(),
    this.balanceBeforePaise = const Value.absent(),
    this.balanceAfterPaise = const Value.absent(),
    this.settledAt = const Value.absent(),
    this.note = const Value.absent(),
    this.uid = const Value.absent(),
  });
  SettlementsCompanion.insert({
    this.id = const Value.absent(),
    required int contactId,
    this.entryId = const Value.absent(),
    required int amountPaise,
    required String direction,
    required int balanceBeforePaise,
    required int balanceAfterPaise,
    required DateTime settledAt,
    this.note = const Value.absent(),
    this.uid = const Value.absent(),
  }) : contactId = Value(contactId),
       amountPaise = Value(amountPaise),
       direction = Value(direction),
       balanceBeforePaise = Value(balanceBeforePaise),
       balanceAfterPaise = Value(balanceAfterPaise),
       settledAt = Value(settledAt);
  static Insertable<Settlement> custom({
    Expression<int>? id,
    Expression<int>? contactId,
    Expression<int>? entryId,
    Expression<int>? amountPaise,
    Expression<String>? direction,
    Expression<int>? balanceBeforePaise,
    Expression<int>? balanceAfterPaise,
    Expression<DateTime>? settledAt,
    Expression<String>? note,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contactId != null) 'contact_id': contactId,
      if (entryId != null) 'entry_id': entryId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (direction != null) 'direction': direction,
      if (balanceBeforePaise != null) 'balance_before_paise': balanceBeforePaise,
      if (balanceAfterPaise != null) 'balance_after_paise': balanceAfterPaise,
      if (settledAt != null) 'settled_at': settledAt,
      if (note != null) 'note': note,
      if (uid != null) 'uid': uid,
    });
  }

  SettlementsCompanion copyWith({
    Value<int>? id,
    Value<int>? contactId,
    Value<int?>? entryId,
    Value<int>? amountPaise,
    Value<String>? direction,
    Value<int>? balanceBeforePaise,
    Value<int>? balanceAfterPaise,
    Value<DateTime>? settledAt,
    Value<String?>? note,
    Value<String?>? uid,
  }) {
    return SettlementsCompanion(
      id: id ?? this.id,
      contactId: contactId ?? this.contactId,
      entryId: entryId ?? this.entryId,
      amountPaise: amountPaise ?? this.amountPaise,
      direction: direction ?? this.direction,
      balanceBeforePaise: balanceBeforePaise ?? this.balanceBeforePaise,
      balanceAfterPaise: balanceAfterPaise ?? this.balanceAfterPaise,
      settledAt: settledAt ?? this.settledAt,
      note: note ?? this.note,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contactId.present) {
      map['contact_id'] = Variable<int>(contactId.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (balanceBeforePaise.present) {
      map['balance_before_paise'] = Variable<int>(balanceBeforePaise.value);
    }
    if (balanceAfterPaise.present) {
      map['balance_after_paise'] = Variable<int>(balanceAfterPaise.value);
    }
    if (settledAt.present) {
      map['settled_at'] = Variable<DateTime>(settledAt.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettlementsCompanion(')
          ..write('id: $id, ')
          ..write('contactId: $contactId, ')
          ..write('entryId: $entryId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('direction: $direction, ')
          ..write('balanceBeforePaise: $balanceBeforePaise, ')
          ..write('balanceAfterPaise: $balanceAfterPaise, ')
          ..write('settledAt: $settledAt, ')
          ..write('note: $note, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $AttachmentsTable extends Attachments with TableInfo<$AttachmentsTable, Attachment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttachmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _ownerTypeMeta = const VerificationMeta('ownerType');
  @override
  late final GeneratedColumn<String> ownerType = GeneratedColumn<String>(
    'owner_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta('ownerId');
  @override
  late final GeneratedColumn<int> ownerId = GeneratedColumn<int>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta('filePath');
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta('mimeType');
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('image/jpeg'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [id, ownerType, ownerId, filePath, mimeType, createdAt, uid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attachments';
  @override
  VerificationContext validateIntegrity(Insertable<Attachment> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('owner_type')) {
      context.handle(_ownerTypeMeta, ownerType.isAcceptableOrUnknown(data['owner_type']!, _ownerTypeMeta));
    } else if (isInserting) {
      context.missing(_ownerTypeMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(_ownerIdMeta, ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta));
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(_filePathMeta, filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta));
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(_mimeTypeMeta, mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Attachment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Attachment(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      ownerType: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}owner_type'])!,
      ownerId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}owner_id'])!,
      filePath: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}file_path'])!,
      mimeType: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mime_type'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $AttachmentsTable createAlias(String alias) {
    return $AttachmentsTable(attachedDatabase, alias);
  }
}

class Attachment extends DataClass implements Insertable<Attachment> {
  final int id;
  final String ownerType;
  final int ownerId;
  final String filePath;
  final String mimeType;
  final DateTime createdAt;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const Attachment({
    required this.id,
    required this.ownerType,
    required this.ownerId,
    required this.filePath,
    required this.mimeType,
    required this.createdAt,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['owner_type'] = Variable<String>(ownerType);
    map['owner_id'] = Variable<int>(ownerId);
    map['file_path'] = Variable<String>(filePath);
    map['mime_type'] = Variable<String>(mimeType);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  AttachmentsCompanion toCompanion(bool nullToAbsent) {
    return AttachmentsCompanion(
      id: Value(id),
      ownerType: Value(ownerType),
      ownerId: Value(ownerId),
      filePath: Value(filePath),
      mimeType: Value(mimeType),
      createdAt: Value(createdAt),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory Attachment.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Attachment(
      id: serializer.fromJson<int>(json['id']),
      ownerType: serializer.fromJson<String>(json['ownerType']),
      ownerId: serializer.fromJson<int>(json['ownerId']),
      filePath: serializer.fromJson<String>(json['filePath']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'ownerType': serializer.toJson<String>(ownerType),
      'ownerId': serializer.toJson<int>(ownerId),
      'filePath': serializer.toJson<String>(filePath),
      'mimeType': serializer.toJson<String>(mimeType),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  Attachment copyWith({
    int? id,
    String? ownerType,
    int? ownerId,
    String? filePath,
    String? mimeType,
    DateTime? createdAt,
    Value<String?> uid = const Value.absent(),
  }) => Attachment(
    id: id ?? this.id,
    ownerType: ownerType ?? this.ownerType,
    ownerId: ownerId ?? this.ownerId,
    filePath: filePath ?? this.filePath,
    mimeType: mimeType ?? this.mimeType,
    createdAt: createdAt ?? this.createdAt,
    uid: uid.present ? uid.value : this.uid,
  );
  Attachment copyWithCompanion(AttachmentsCompanion data) {
    return Attachment(
      id: data.id.present ? data.id.value : this.id,
      ownerType: data.ownerType.present ? data.ownerType.value : this.ownerType,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Attachment(')
          ..write('id: $id, ')
          ..write('ownerType: $ownerType, ')
          ..write('ownerId: $ownerId, ')
          ..write('filePath: $filePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, ownerType, ownerId, filePath, mimeType, createdAt, uid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Attachment &&
          other.id == this.id &&
          other.ownerType == this.ownerType &&
          other.ownerId == this.ownerId &&
          other.filePath == this.filePath &&
          other.mimeType == this.mimeType &&
          other.createdAt == this.createdAt &&
          other.uid == this.uid);
}

class AttachmentsCompanion extends UpdateCompanion<Attachment> {
  final Value<int> id;
  final Value<String> ownerType;
  final Value<int> ownerId;
  final Value<String> filePath;
  final Value<String> mimeType;
  final Value<DateTime> createdAt;
  final Value<String?> uid;
  const AttachmentsCompanion({
    this.id = const Value.absent(),
    this.ownerType = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.filePath = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.uid = const Value.absent(),
  });
  AttachmentsCompanion.insert({
    this.id = const Value.absent(),
    required String ownerType,
    required int ownerId,
    required String filePath,
    this.mimeType = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.uid = const Value.absent(),
  }) : ownerType = Value(ownerType),
       ownerId = Value(ownerId),
       filePath = Value(filePath);
  static Insertable<Attachment> custom({
    Expression<int>? id,
    Expression<String>? ownerType,
    Expression<int>? ownerId,
    Expression<String>? filePath,
    Expression<String>? mimeType,
    Expression<DateTime>? createdAt,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerType != null) 'owner_type': ownerType,
      if (ownerId != null) 'owner_id': ownerId,
      if (filePath != null) 'file_path': filePath,
      if (mimeType != null) 'mime_type': mimeType,
      if (createdAt != null) 'created_at': createdAt,
      if (uid != null) 'uid': uid,
    });
  }

  AttachmentsCompanion copyWith({
    Value<int>? id,
    Value<String>? ownerType,
    Value<int>? ownerId,
    Value<String>? filePath,
    Value<String>? mimeType,
    Value<DateTime>? createdAt,
    Value<String?>? uid,
  }) {
    return AttachmentsCompanion(
      id: id ?? this.id,
      ownerType: ownerType ?? this.ownerType,
      ownerId: ownerId ?? this.ownerId,
      filePath: filePath ?? this.filePath,
      mimeType: mimeType ?? this.mimeType,
      createdAt: createdAt ?? this.createdAt,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (ownerType.present) {
      map['owner_type'] = Variable<String>(ownerType.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<int>(ownerId.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttachmentsCompanion(')
          ..write('id: $id, ')
          ..write('ownerType: $ownerType, ')
          ..write('ownerId: $ownerId, ')
          ..write('filePath: $filePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $BudgetsTable extends Budgets with TableInfo<$BudgetsTable, Budget> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE REFERENCES categories (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _monthlyLimitPaiseMeta = const VerificationMeta('monthlyLimitPaise');
  @override
  late final GeneratedColumn<int> monthlyLimitPaise = GeneratedColumn<int>(
    'monthly_limit_paise',
    aliasedName,
    false,
    check: () => ComparableExpr(monthlyLimitPaise).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [id, categoryId, monthlyLimitPaise, isActive, createdAt, uid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budgets';
  @override
  VerificationContext validateIntegrity(Insertable<Budget> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('category_id')) {
      context.handle(_categoryIdMeta, categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('monthly_limit_paise')) {
      context.handle(
        _monthlyLimitPaiseMeta,
        monthlyLimitPaise.isAcceptableOrUnknown(data['monthly_limit_paise']!, _monthlyLimitPaiseMeta),
      );
    } else if (isInserting) {
      context.missing(_monthlyLimitPaiseMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta, isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Budget map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Budget(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      categoryId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}category_id']),
      monthlyLimitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}monthly_limit_paise'],
      )!,
      isActive: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $BudgetsTable createAlias(String alias) {
    return $BudgetsTable(attachedDatabase, alias);
  }
}

class Budget extends DataClass implements Insertable<Budget> {
  final int id;
  final int? categoryId;
  final int monthlyLimitPaise;
  final bool isActive;
  final DateTime createdAt;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const Budget({
    required this.id,
    this.categoryId,
    required this.monthlyLimitPaise,
    required this.isActive,
    required this.createdAt,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    map['monthly_limit_paise'] = Variable<int>(monthlyLimitPaise);
    map['is_active'] = Variable<bool>(isActive);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  BudgetsCompanion toCompanion(bool nullToAbsent) {
    return BudgetsCompanion(
      id: Value(id),
      categoryId: categoryId == null && nullToAbsent ? const Value.absent() : Value(categoryId),
      monthlyLimitPaise: Value(monthlyLimitPaise),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory Budget.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Budget(
      id: serializer.fromJson<int>(json['id']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      monthlyLimitPaise: serializer.fromJson<int>(json['monthlyLimitPaise']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'categoryId': serializer.toJson<int?>(categoryId),
      'monthlyLimitPaise': serializer.toJson<int>(monthlyLimitPaise),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  Budget copyWith({
    int? id,
    Value<int?> categoryId = const Value.absent(),
    int? monthlyLimitPaise,
    bool? isActive,
    DateTime? createdAt,
    Value<String?> uid = const Value.absent(),
  }) => Budget(
    id: id ?? this.id,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    monthlyLimitPaise: monthlyLimitPaise ?? this.monthlyLimitPaise,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    uid: uid.present ? uid.value : this.uid,
  );
  Budget copyWithCompanion(BudgetsCompanion data) {
    return Budget(
      id: data.id.present ? data.id.value : this.id,
      categoryId: data.categoryId.present ? data.categoryId.value : this.categoryId,
      monthlyLimitPaise: data.monthlyLimitPaise.present ? data.monthlyLimitPaise.value : this.monthlyLimitPaise,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Budget(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('monthlyLimitPaise: $monthlyLimitPaise, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, categoryId, monthlyLimitPaise, isActive, createdAt, uid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Budget &&
          other.id == this.id &&
          other.categoryId == this.categoryId &&
          other.monthlyLimitPaise == this.monthlyLimitPaise &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.uid == this.uid);
}

class BudgetsCompanion extends UpdateCompanion<Budget> {
  final Value<int> id;
  final Value<int?> categoryId;
  final Value<int> monthlyLimitPaise;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  final Value<String?> uid;
  const BudgetsCompanion({
    this.id = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.monthlyLimitPaise = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.uid = const Value.absent(),
  });
  BudgetsCompanion.insert({
    this.id = const Value.absent(),
    this.categoryId = const Value.absent(),
    required int monthlyLimitPaise,
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.uid = const Value.absent(),
  }) : monthlyLimitPaise = Value(monthlyLimitPaise);
  static Insertable<Budget> custom({
    Expression<int>? id,
    Expression<int>? categoryId,
    Expression<int>? monthlyLimitPaise,
    Expression<bool>? isActive,
    Expression<DateTime>? createdAt,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (categoryId != null) 'category_id': categoryId,
      if (monthlyLimitPaise != null) 'monthly_limit_paise': monthlyLimitPaise,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (uid != null) 'uid': uid,
    });
  }

  BudgetsCompanion copyWith({
    Value<int>? id,
    Value<int?>? categoryId,
    Value<int>? monthlyLimitPaise,
    Value<bool>? isActive,
    Value<DateTime>? createdAt,
    Value<String?>? uid,
  }) {
    return BudgetsCompanion(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      monthlyLimitPaise: monthlyLimitPaise ?? this.monthlyLimitPaise,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (monthlyLimitPaise.present) {
      map['monthly_limit_paise'] = Variable<int>(monthlyLimitPaise.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetsCompanion(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('monthlyLimitPaise: $monthlyLimitPaise, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(Insertable<AppSetting> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  const AppSetting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory AppSetting.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(key: serializer.fromJson<String>(json['key']), value: serializer.fromJson<String>(json['value']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'key': serializer.toJson<String>(key), 'value': serializer.toJson<String>(value)};
  }

  AppSetting copyWith({String? key, String? value}) => AppSetting(key: key ?? this.key, value: value ?? this.value);
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is AppSetting && other.key == this.key && other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({required String key, required String value, this.rowid = const Value.absent()})
    : key = Value(key),
      value = Value(value);
  static Insertable<AppSetting> custom({Expression<String>? key, Expression<String>? value, Expression<int>? rowid}) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return AppSettingsCompanion(key: key ?? this.key, value: value ?? this.value, rowid: rowid ?? this.rowid);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationEventsTable extends NotificationEvents with TableInfo<$NotificationEventsTable, NotificationEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderMeta = const VerificationMeta('sender');
  @override
  late final GeneratedColumn<String> sender = GeneratedColumn<String>(
    'sender',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta('receivedAt');
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta('contentHash');
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES transactions (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    source,
    sender,
    receivedAt,
    contentHash,
    status,
    transactionId,
    reason,
    body,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notification_events';
  @override
  VerificationContext validateIntegrity(Insertable<NotificationEvent> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('sender')) {
      context.handle(_senderMeta, sender.isAcceptableOrUnknown(data['sender']!, _senderMeta));
    } else if (isInserting) {
      context.missing(_senderMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(_receivedAtMeta, receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta));
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(_contentHashMeta, contentHash.isAcceptableOrUnknown(data['content_hash']!, _contentHashMeta));
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(data['transaction_id']!, _transactionIdMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta, reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    if (data.containsKey('body')) {
      context.handle(_bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NotificationEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationEvent(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      sender: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sender'])!,
      receivedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}received_at'])!,
      contentHash: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}content_hash'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      transactionId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}transaction_id']),
      reason: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reason']),
      body: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}body']),
    );
  }

  @override
  $NotificationEventsTable createAlias(String alias) {
    return $NotificationEventsTable(attachedDatabase, alias);
  }
}

class NotificationEvent extends DataClass implements Insertable<NotificationEvent> {
  final int id;
  final String source;
  final String sender;
  final DateTime receivedAt;
  final String contentHash;
  final String status;
  final int? transactionId;
  final String? reason;
  final String? body;
  const NotificationEvent({
    required this.id,
    required this.source,
    required this.sender,
    required this.receivedAt,
    required this.contentHash,
    required this.status,
    this.transactionId,
    this.reason,
    this.body,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source'] = Variable<String>(source);
    map['sender'] = Variable<String>(sender);
    map['received_at'] = Variable<DateTime>(receivedAt);
    map['content_hash'] = Variable<String>(contentHash);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<int>(transactionId);
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    return map;
  }

  NotificationEventsCompanion toCompanion(bool nullToAbsent) {
    return NotificationEventsCompanion(
      id: Value(id),
      source: Value(source),
      sender: Value(sender),
      receivedAt: Value(receivedAt),
      contentHash: Value(contentHash),
      status: Value(status),
      transactionId: transactionId == null && nullToAbsent ? const Value.absent() : Value(transactionId),
      reason: reason == null && nullToAbsent ? const Value.absent() : Value(reason),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
    );
  }

  factory NotificationEvent.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationEvent(
      id: serializer.fromJson<int>(json['id']),
      source: serializer.fromJson<String>(json['source']),
      sender: serializer.fromJson<String>(json['sender']),
      receivedAt: serializer.fromJson<DateTime>(json['receivedAt']),
      contentHash: serializer.fromJson<String>(json['contentHash']),
      status: serializer.fromJson<String>(json['status']),
      transactionId: serializer.fromJson<int?>(json['transactionId']),
      reason: serializer.fromJson<String?>(json['reason']),
      body: serializer.fromJson<String?>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'source': serializer.toJson<String>(source),
      'sender': serializer.toJson<String>(sender),
      'receivedAt': serializer.toJson<DateTime>(receivedAt),
      'contentHash': serializer.toJson<String>(contentHash),
      'status': serializer.toJson<String>(status),
      'transactionId': serializer.toJson<int?>(transactionId),
      'reason': serializer.toJson<String?>(reason),
      'body': serializer.toJson<String?>(body),
    };
  }

  NotificationEvent copyWith({
    int? id,
    String? source,
    String? sender,
    DateTime? receivedAt,
    String? contentHash,
    String? status,
    Value<int?> transactionId = const Value.absent(),
    Value<String?> reason = const Value.absent(),
    Value<String?> body = const Value.absent(),
  }) => NotificationEvent(
    id: id ?? this.id,
    source: source ?? this.source,
    sender: sender ?? this.sender,
    receivedAt: receivedAt ?? this.receivedAt,
    contentHash: contentHash ?? this.contentHash,
    status: status ?? this.status,
    transactionId: transactionId.present ? transactionId.value : this.transactionId,
    reason: reason.present ? reason.value : this.reason,
    body: body.present ? body.value : this.body,
  );
  NotificationEvent copyWithCompanion(NotificationEventsCompanion data) {
    return NotificationEvent(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      sender: data.sender.present ? data.sender.value : this.sender,
      receivedAt: data.receivedAt.present ? data.receivedAt.value : this.receivedAt,
      contentHash: data.contentHash.present ? data.contentHash.value : this.contentHash,
      status: data.status.present ? data.status.value : this.status,
      transactionId: data.transactionId.present ? data.transactionId.value : this.transactionId,
      reason: data.reason.present ? data.reason.value : this.reason,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationEvent(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('sender: $sender, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('contentHash: $contentHash, ')
          ..write('status: $status, ')
          ..write('transactionId: $transactionId, ')
          ..write('reason: $reason, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, source, sender, receivedAt, contentHash, status, transactionId, reason, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationEvent &&
          other.id == this.id &&
          other.source == this.source &&
          other.sender == this.sender &&
          other.receivedAt == this.receivedAt &&
          other.contentHash == this.contentHash &&
          other.status == this.status &&
          other.transactionId == this.transactionId &&
          other.reason == this.reason &&
          other.body == this.body);
}

class NotificationEventsCompanion extends UpdateCompanion<NotificationEvent> {
  final Value<int> id;
  final Value<String> source;
  final Value<String> sender;
  final Value<DateTime> receivedAt;
  final Value<String> contentHash;
  final Value<String> status;
  final Value<int?> transactionId;
  final Value<String?> reason;
  final Value<String?> body;
  const NotificationEventsCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.sender = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.status = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.reason = const Value.absent(),
    this.body = const Value.absent(),
  });
  NotificationEventsCompanion.insert({
    this.id = const Value.absent(),
    required String source,
    required String sender,
    required DateTime receivedAt,
    required String contentHash,
    required String status,
    this.transactionId = const Value.absent(),
    this.reason = const Value.absent(),
    this.body = const Value.absent(),
  }) : source = Value(source),
       sender = Value(sender),
       receivedAt = Value(receivedAt),
       contentHash = Value(contentHash),
       status = Value(status);
  static Insertable<NotificationEvent> custom({
    Expression<int>? id,
    Expression<String>? source,
    Expression<String>? sender,
    Expression<DateTime>? receivedAt,
    Expression<String>? contentHash,
    Expression<String>? status,
    Expression<int>? transactionId,
    Expression<String>? reason,
    Expression<String>? body,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (sender != null) 'sender': sender,
      if (receivedAt != null) 'received_at': receivedAt,
      if (contentHash != null) 'content_hash': contentHash,
      if (status != null) 'status': status,
      if (transactionId != null) 'transaction_id': transactionId,
      if (reason != null) 'reason': reason,
      if (body != null) 'body': body,
    });
  }

  NotificationEventsCompanion copyWith({
    Value<int>? id,
    Value<String>? source,
    Value<String>? sender,
    Value<DateTime>? receivedAt,
    Value<String>? contentHash,
    Value<String>? status,
    Value<int?>? transactionId,
    Value<String?>? reason,
    Value<String?>? body,
  }) {
    return NotificationEventsCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      sender: sender ?? this.sender,
      receivedAt: receivedAt ?? this.receivedAt,
      contentHash: contentHash ?? this.contentHash,
      status: status ?? this.status,
      transactionId: transactionId ?? this.transactionId,
      reason: reason ?? this.reason,
      body: body ?? this.body,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (sender.present) {
      map['sender'] = Variable<String>(sender.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationEventsCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('sender: $sender, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('contentHash: $contentHash, ')
          ..write('status: $status, ')
          ..write('transactionId: $transactionId, ')
          ..write('reason: $reason, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }
}

class $ImportJobsTable extends ImportJobs with TableInfo<$ImportJobsTable, ImportJob> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta('finishedAt');
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalItemsMeta = const VerificationMeta('totalItems');
  @override
  late final GeneratedColumn<int> totalItems = GeneratedColumn<int>(
    'total_items',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _importedMeta = const VerificationMeta('imported');
  @override
  late final GeneratedColumn<int> imported = GeneratedColumn<int>(
    'imported',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _duplicatesMeta = const VerificationMeta('duplicates');
  @override
  late final GeneratedColumn<int> duplicates = GeneratedColumn<int>(
    'duplicates',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ignoredMeta = const VerificationMeta('ignored');
  @override
  late final GeneratedColumn<int> ignored = GeneratedColumn<int>(
    'ignored',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _failedMeta = const VerificationMeta('failed');
  @override
  late final GeneratedColumn<int> failed = GeneratedColumn<int>(
    'failed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    status,
    startedAt,
    finishedAt,
    totalItems,
    imported,
    duplicates,
    ignored,
    failed,
    error,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_jobs';
  @override
  VerificationContext validateIntegrity(Insertable<ImportJob> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta, startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(_finishedAtMeta, finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta));
    }
    if (data.containsKey('total_items')) {
      context.handle(_totalItemsMeta, totalItems.isAcceptableOrUnknown(data['total_items']!, _totalItemsMeta));
    }
    if (data.containsKey('imported')) {
      context.handle(_importedMeta, imported.isAcceptableOrUnknown(data['imported']!, _importedMeta));
    }
    if (data.containsKey('duplicates')) {
      context.handle(_duplicatesMeta, duplicates.isAcceptableOrUnknown(data['duplicates']!, _duplicatesMeta));
    }
    if (data.containsKey('ignored')) {
      context.handle(_ignoredMeta, ignored.isAcceptableOrUnknown(data['ignored']!, _ignoredMeta));
    }
    if (data.containsKey('failed')) {
      context.handle(_failedMeta, failed.isAcceptableOrUnknown(data['failed']!, _failedMeta));
    }
    if (data.containsKey('error')) {
      context.handle(_errorMeta, error.isAcceptableOrUnknown(data['error']!, _errorMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ImportJob map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportJob(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      type: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      startedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}started_at'])!,
      finishedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}finished_at']),
      totalItems: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}total_items'])!,
      imported: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}imported'])!,
      duplicates: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}duplicates'])!,
      ignored: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ignored'])!,
      failed: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}failed'])!,
      error: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}error']),
    );
  }

  @override
  $ImportJobsTable createAlias(String alias) {
    return $ImportJobsTable(attachedDatabase, alias);
  }
}

class ImportJob extends DataClass implements Insertable<ImportJob> {
  final int id;
  final String type;
  final String status;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final int totalItems;
  final int imported;
  final int duplicates;
  final int ignored;
  final int failed;
  final String? error;
  const ImportJob({
    required this.id,
    required this.type,
    required this.status,
    required this.startedAt,
    this.finishedAt,
    required this.totalItems,
    required this.imported,
    required this.duplicates,
    required this.ignored,
    required this.failed,
    this.error,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['type'] = Variable<String>(type);
    map['status'] = Variable<String>(status);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    map['total_items'] = Variable<int>(totalItems);
    map['imported'] = Variable<int>(imported);
    map['duplicates'] = Variable<int>(duplicates);
    map['ignored'] = Variable<int>(ignored);
    map['failed'] = Variable<int>(failed);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    return map;
  }

  ImportJobsCompanion toCompanion(bool nullToAbsent) {
    return ImportJobsCompanion(
      id: Value(id),
      type: Value(type),
      status: Value(status),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent ? const Value.absent() : Value(finishedAt),
      totalItems: Value(totalItems),
      imported: Value(imported),
      duplicates: Value(duplicates),
      ignored: Value(ignored),
      failed: Value(failed),
      error: error == null && nullToAbsent ? const Value.absent() : Value(error),
    );
  }

  factory ImportJob.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportJob(
      id: serializer.fromJson<int>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      status: serializer.fromJson<String>(json['status']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      totalItems: serializer.fromJson<int>(json['totalItems']),
      imported: serializer.fromJson<int>(json['imported']),
      duplicates: serializer.fromJson<int>(json['duplicates']),
      ignored: serializer.fromJson<int>(json['ignored']),
      failed: serializer.fromJson<int>(json['failed']),
      error: serializer.fromJson<String?>(json['error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'type': serializer.toJson<String>(type),
      'status': serializer.toJson<String>(status),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'totalItems': serializer.toJson<int>(totalItems),
      'imported': serializer.toJson<int>(imported),
      'duplicates': serializer.toJson<int>(duplicates),
      'ignored': serializer.toJson<int>(ignored),
      'failed': serializer.toJson<int>(failed),
      'error': serializer.toJson<String?>(error),
    };
  }

  ImportJob copyWith({
    int? id,
    String? type,
    String? status,
    DateTime? startedAt,
    Value<DateTime?> finishedAt = const Value.absent(),
    int? totalItems,
    int? imported,
    int? duplicates,
    int? ignored,
    int? failed,
    Value<String?> error = const Value.absent(),
  }) => ImportJob(
    id: id ?? this.id,
    type: type ?? this.type,
    status: status ?? this.status,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    totalItems: totalItems ?? this.totalItems,
    imported: imported ?? this.imported,
    duplicates: duplicates ?? this.duplicates,
    ignored: ignored ?? this.ignored,
    failed: failed ?? this.failed,
    error: error.present ? error.value : this.error,
  );
  ImportJob copyWithCompanion(ImportJobsCompanion data) {
    return ImportJob(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      status: data.status.present ? data.status.value : this.status,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present ? data.finishedAt.value : this.finishedAt,
      totalItems: data.totalItems.present ? data.totalItems.value : this.totalItems,
      imported: data.imported.present ? data.imported.value : this.imported,
      duplicates: data.duplicates.present ? data.duplicates.value : this.duplicates,
      ignored: data.ignored.present ? data.ignored.value : this.ignored,
      failed: data.failed.present ? data.failed.value : this.failed,
      error: data.error.present ? data.error.value : this.error,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportJob(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('status: $status, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('totalItems: $totalItems, ')
          ..write('imported: $imported, ')
          ..write('duplicates: $duplicates, ')
          ..write('ignored: $ignored, ')
          ..write('failed: $failed, ')
          ..write('error: $error')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, type, status, startedAt, finishedAt, totalItems, imported, duplicates, ignored, failed, error);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportJob &&
          other.id == this.id &&
          other.type == this.type &&
          other.status == this.status &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.totalItems == this.totalItems &&
          other.imported == this.imported &&
          other.duplicates == this.duplicates &&
          other.ignored == this.ignored &&
          other.failed == this.failed &&
          other.error == this.error);
}

class ImportJobsCompanion extends UpdateCompanion<ImportJob> {
  final Value<int> id;
  final Value<String> type;
  final Value<String> status;
  final Value<DateTime> startedAt;
  final Value<DateTime?> finishedAt;
  final Value<int> totalItems;
  final Value<int> imported;
  final Value<int> duplicates;
  final Value<int> ignored;
  final Value<int> failed;
  final Value<String?> error;
  const ImportJobsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.status = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.totalItems = const Value.absent(),
    this.imported = const Value.absent(),
    this.duplicates = const Value.absent(),
    this.ignored = const Value.absent(),
    this.failed = const Value.absent(),
    this.error = const Value.absent(),
  });
  ImportJobsCompanion.insert({
    this.id = const Value.absent(),
    required String type,
    required String status,
    required DateTime startedAt,
    this.finishedAt = const Value.absent(),
    this.totalItems = const Value.absent(),
    this.imported = const Value.absent(),
    this.duplicates = const Value.absent(),
    this.ignored = const Value.absent(),
    this.failed = const Value.absent(),
    this.error = const Value.absent(),
  }) : type = Value(type),
       status = Value(status),
       startedAt = Value(startedAt);
  static Insertable<ImportJob> custom({
    Expression<int>? id,
    Expression<String>? type,
    Expression<String>? status,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? finishedAt,
    Expression<int>? totalItems,
    Expression<int>? imported,
    Expression<int>? duplicates,
    Expression<int>? ignored,
    Expression<int>? failed,
    Expression<String>? error,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (status != null) 'status': status,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (totalItems != null) 'total_items': totalItems,
      if (imported != null) 'imported': imported,
      if (duplicates != null) 'duplicates': duplicates,
      if (ignored != null) 'ignored': ignored,
      if (failed != null) 'failed': failed,
      if (error != null) 'error': error,
    });
  }

  ImportJobsCompanion copyWith({
    Value<int>? id,
    Value<String>? type,
    Value<String>? status,
    Value<DateTime>? startedAt,
    Value<DateTime?>? finishedAt,
    Value<int>? totalItems,
    Value<int>? imported,
    Value<int>? duplicates,
    Value<int>? ignored,
    Value<int>? failed,
    Value<String?>? error,
  }) {
    return ImportJobsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      totalItems: totalItems ?? this.totalItems,
      imported: imported ?? this.imported,
      duplicates: duplicates ?? this.duplicates,
      ignored: ignored ?? this.ignored,
      failed: failed ?? this.failed,
      error: error ?? this.error,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (totalItems.present) {
      map['total_items'] = Variable<int>(totalItems.value);
    }
    if (imported.present) {
      map['imported'] = Variable<int>(imported.value);
    }
    if (duplicates.present) {
      map['duplicates'] = Variable<int>(duplicates.value);
    }
    if (ignored.present) {
      map['ignored'] = Variable<int>(ignored.value);
    }
    if (failed.present) {
      map['failed'] = Variable<int>(failed.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportJobsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('status: $status, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('totalItems: $totalItems, ')
          ..write('imported: $imported, ')
          ..write('duplicates: $duplicates, ')
          ..write('ignored: $ignored, ')
          ..write('failed: $failed, ')
          ..write('error: $error')
          ..write(')'))
        .toString();
  }
}

class $AuditLogsTable extends AuditLogs with TableInfo<$AuditLogsTable, AuditLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuditLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta('entityType');
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta('entityId');
  @override
  late final GeneratedColumn<int> entityId = GeneratedColumn<int>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _beforeJsonMeta = const VerificationMeta('beforeJson');
  @override
  late final GeneratedColumn<String> beforeJson = GeneratedColumn<String>(
    'before_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _afterJsonMeta = const VerificationMeta('afterJson');
  @override
  late final GeneratedColumn<String> afterJson = GeneratedColumn<String>(
    'after_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, entityType, entityId, action, beforeJson, afterJson, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audit_logs';
  @override
  VerificationContext validateIntegrity(Insertable<AuditLog> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entity_type')) {
      context.handle(_entityTypeMeta, entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta));
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(_entityIdMeta, entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta));
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('action')) {
      context.handle(_actionMeta, action.isAcceptableOrUnknown(data['action']!, _actionMeta));
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('before_json')) {
      context.handle(_beforeJsonMeta, beforeJson.isAcceptableOrUnknown(data['before_json']!, _beforeJsonMeta));
    }
    if (data.containsKey('after_json')) {
      context.handle(_afterJsonMeta, afterJson.isAcceptableOrUnknown(data['after_json']!, _afterJsonMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AuditLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditLog(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entityType: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}entity_type'])!,
      entityId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}entity_id'])!,
      action: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}action'])!,
      beforeJson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}before_json']),
      afterJson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}after_json']),
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
    );
  }

  @override
  $AuditLogsTable createAlias(String alias) {
    return $AuditLogsTable(attachedDatabase, alias);
  }
}

class AuditLog extends DataClass implements Insertable<AuditLog> {
  final int id;
  final String entityType;
  final int entityId;
  final String action;
  final String? beforeJson;
  final String? afterJson;
  final DateTime at;
  const AuditLog({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.action,
    this.beforeJson,
    this.afterJson,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<int>(entityId);
    map['action'] = Variable<String>(action);
    if (!nullToAbsent || beforeJson != null) {
      map['before_json'] = Variable<String>(beforeJson);
    }
    if (!nullToAbsent || afterJson != null) {
      map['after_json'] = Variable<String>(afterJson);
    }
    map['at'] = Variable<DateTime>(at);
    return map;
  }

  AuditLogsCompanion toCompanion(bool nullToAbsent) {
    return AuditLogsCompanion(
      id: Value(id),
      entityType: Value(entityType),
      entityId: Value(entityId),
      action: Value(action),
      beforeJson: beforeJson == null && nullToAbsent ? const Value.absent() : Value(beforeJson),
      afterJson: afterJson == null && nullToAbsent ? const Value.absent() : Value(afterJson),
      at: Value(at),
    );
  }

  factory AuditLog.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditLog(
      id: serializer.fromJson<int>(json['id']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<int>(json['entityId']),
      action: serializer.fromJson<String>(json['action']),
      beforeJson: serializer.fromJson<String?>(json['beforeJson']),
      afterJson: serializer.fromJson<String?>(json['afterJson']),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<int>(entityId),
      'action': serializer.toJson<String>(action),
      'beforeJson': serializer.toJson<String?>(beforeJson),
      'afterJson': serializer.toJson<String?>(afterJson),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  AuditLog copyWith({
    int? id,
    String? entityType,
    int? entityId,
    String? action,
    Value<String?> beforeJson = const Value.absent(),
    Value<String?> afterJson = const Value.absent(),
    DateTime? at,
  }) => AuditLog(
    id: id ?? this.id,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    action: action ?? this.action,
    beforeJson: beforeJson.present ? beforeJson.value : this.beforeJson,
    afterJson: afterJson.present ? afterJson.value : this.afterJson,
    at: at ?? this.at,
  );
  AuditLog copyWithCompanion(AuditLogsCompanion data) {
    return AuditLog(
      id: data.id.present ? data.id.value : this.id,
      entityType: data.entityType.present ? data.entityType.value : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      action: data.action.present ? data.action.value : this.action,
      beforeJson: data.beforeJson.present ? data.beforeJson.value : this.beforeJson,
      afterJson: data.afterJson.present ? data.afterJson.value : this.afterJson,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditLog(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('action: $action, ')
          ..write('beforeJson: $beforeJson, ')
          ..write('afterJson: $afterJson, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entityType, entityId, action, beforeJson, afterJson, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditLog &&
          other.id == this.id &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.action == this.action &&
          other.beforeJson == this.beforeJson &&
          other.afterJson == this.afterJson &&
          other.at == this.at);
}

class AuditLogsCompanion extends UpdateCompanion<AuditLog> {
  final Value<int> id;
  final Value<String> entityType;
  final Value<int> entityId;
  final Value<String> action;
  final Value<String?> beforeJson;
  final Value<String?> afterJson;
  final Value<DateTime> at;
  const AuditLogsCompanion({
    this.id = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.action = const Value.absent(),
    this.beforeJson = const Value.absent(),
    this.afterJson = const Value.absent(),
    this.at = const Value.absent(),
  });
  AuditLogsCompanion.insert({
    this.id = const Value.absent(),
    required String entityType,
    required int entityId,
    required String action,
    this.beforeJson = const Value.absent(),
    this.afterJson = const Value.absent(),
    this.at = const Value.absent(),
  }) : entityType = Value(entityType),
       entityId = Value(entityId),
       action = Value(action);
  static Insertable<AuditLog> custom({
    Expression<int>? id,
    Expression<String>? entityType,
    Expression<int>? entityId,
    Expression<String>? action,
    Expression<String>? beforeJson,
    Expression<String>? afterJson,
    Expression<DateTime>? at,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (action != null) 'action': action,
      if (beforeJson != null) 'before_json': beforeJson,
      if (afterJson != null) 'after_json': afterJson,
      if (at != null) 'at': at,
    });
  }

  AuditLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? entityType,
    Value<int>? entityId,
    Value<String>? action,
    Value<String?>? beforeJson,
    Value<String?>? afterJson,
    Value<DateTime>? at,
  }) {
    return AuditLogsCompanion(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      action: action ?? this.action,
      beforeJson: beforeJson ?? this.beforeJson,
      afterJson: afterJson ?? this.afterJson,
      at: at ?? this.at,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<int>(entityId.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (beforeJson.present) {
      map['before_json'] = Variable<String>(beforeJson.value);
    }
    if (afterJson.present) {
      map['after_json'] = Variable<String>(afterJson.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditLogsCompanion(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('action: $action, ')
          ..write('beforeJson: $beforeJson, ')
          ..write('afterJson: $afterJson, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }
}

class $CardDetailsTable extends CardDetails with TableInfo<$CardDetailsTable, CardDetail> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CardDetailsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE REFERENCES bank_accounts (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _creditLimitPaiseMeta = const VerificationMeta('creditLimitPaise');
  @override
  late final GeneratedColumn<int> creditLimitPaise = GeneratedColumn<int>(
    'credit_limit_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statementDayMeta = const VerificationMeta('statementDay');
  @override
  late final GeneratedColumn<int> statementDay = GeneratedColumn<int>(
    'statement_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  @override
  late final GeneratedColumn<int> dueDay = GeneratedColumn<int>(
    'due_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastStatementPaiseMeta = const VerificationMeta('lastStatementPaise');
  @override
  late final GeneratedColumn<int> lastStatementPaise = GeneratedColumn<int>(
    'last_statement_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastMinDuePaiseMeta = const VerificationMeta('lastMinDuePaise');
  @override
  late final GeneratedColumn<int> lastMinDuePaise = GeneratedColumn<int>(
    'last_min_due_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastStatementAtMeta = const VerificationMeta('lastStatementAt');
  @override
  late final GeneratedColumn<DateTime> lastStatementAt = GeneratedColumn<DateTime>(
    'last_statement_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastDueDateMeta = const VerificationMeta('lastDueDate');
  @override
  late final GeneratedColumn<DateTime> lastDueDate = GeneratedColumn<DateTime>(
    'last_due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _billPaidAtMeta = const VerificationMeta('billPaidAt');
  @override
  late final GeneratedColumn<DateTime> billPaidAt = GeneratedColumn<DateTime>(
    'bill_paid_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    creditLimitPaise,
    statementDay,
    dueDay,
    lastStatementPaise,
    lastMinDuePaise,
    lastStatementAt,
    lastDueDate,
    billPaidAt,
    updatedAt,
    uid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'card_details';
  @override
  VerificationContext validateIntegrity(Insertable<CardDetail> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('credit_limit_paise')) {
      context.handle(
        _creditLimitPaiseMeta,
        creditLimitPaise.isAcceptableOrUnknown(data['credit_limit_paise']!, _creditLimitPaiseMeta),
      );
    }
    if (data.containsKey('statement_day')) {
      context.handle(_statementDayMeta, statementDay.isAcceptableOrUnknown(data['statement_day']!, _statementDayMeta));
    }
    if (data.containsKey('due_day')) {
      context.handle(_dueDayMeta, dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta));
    }
    if (data.containsKey('last_statement_paise')) {
      context.handle(
        _lastStatementPaiseMeta,
        lastStatementPaise.isAcceptableOrUnknown(data['last_statement_paise']!, _lastStatementPaiseMeta),
      );
    }
    if (data.containsKey('last_min_due_paise')) {
      context.handle(
        _lastMinDuePaiseMeta,
        lastMinDuePaise.isAcceptableOrUnknown(data['last_min_due_paise']!, _lastMinDuePaiseMeta),
      );
    }
    if (data.containsKey('last_statement_at')) {
      context.handle(
        _lastStatementAtMeta,
        lastStatementAt.isAcceptableOrUnknown(data['last_statement_at']!, _lastStatementAtMeta),
      );
    }
    if (data.containsKey('last_due_date')) {
      context.handle(_lastDueDateMeta, lastDueDate.isAcceptableOrUnknown(data['last_due_date']!, _lastDueDateMeta));
    }
    if (data.containsKey('bill_paid_at')) {
      context.handle(_billPaidAtMeta, billPaidAt.isAcceptableOrUnknown(data['bill_paid_at']!, _billPaidAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CardDetail map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CardDetail(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}account_id'])!,
      creditLimitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_limit_paise'],
      ),
      statementDay: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}statement_day']),
      dueDay: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}due_day']),
      lastStatementPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_statement_paise'],
      ),
      lastMinDuePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_min_due_paise'],
      ),
      lastStatementAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_statement_at'],
      ),
      lastDueDate: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}last_due_date']),
      billPaidAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}bill_paid_at']),
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $CardDetailsTable createAlias(String alias) {
    return $CardDetailsTable(attachedDatabase, alias);
  }
}

class CardDetail extends DataClass implements Insertable<CardDetail> {
  final int id;
  final int accountId;
  final int? creditLimitPaise;
  final int? statementDay;
  final int? dueDay;
  final int? lastStatementPaise;
  final int? lastMinDuePaise;
  final DateTime? lastStatementAt;
  final DateTime? lastDueDate;
  final DateTime? billPaidAt;
  final DateTime updatedAt;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const CardDetail({
    required this.id,
    required this.accountId,
    this.creditLimitPaise,
    this.statementDay,
    this.dueDay,
    this.lastStatementPaise,
    this.lastMinDuePaise,
    this.lastStatementAt,
    this.lastDueDate,
    this.billPaidAt,
    required this.updatedAt,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['account_id'] = Variable<int>(accountId);
    if (!nullToAbsent || creditLimitPaise != null) {
      map['credit_limit_paise'] = Variable<int>(creditLimitPaise);
    }
    if (!nullToAbsent || statementDay != null) {
      map['statement_day'] = Variable<int>(statementDay);
    }
    if (!nullToAbsent || dueDay != null) {
      map['due_day'] = Variable<int>(dueDay);
    }
    if (!nullToAbsent || lastStatementPaise != null) {
      map['last_statement_paise'] = Variable<int>(lastStatementPaise);
    }
    if (!nullToAbsent || lastMinDuePaise != null) {
      map['last_min_due_paise'] = Variable<int>(lastMinDuePaise);
    }
    if (!nullToAbsent || lastStatementAt != null) {
      map['last_statement_at'] = Variable<DateTime>(lastStatementAt);
    }
    if (!nullToAbsent || lastDueDate != null) {
      map['last_due_date'] = Variable<DateTime>(lastDueDate);
    }
    if (!nullToAbsent || billPaidAt != null) {
      map['bill_paid_at'] = Variable<DateTime>(billPaidAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  CardDetailsCompanion toCompanion(bool nullToAbsent) {
    return CardDetailsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      creditLimitPaise: creditLimitPaise == null && nullToAbsent ? const Value.absent() : Value(creditLimitPaise),
      statementDay: statementDay == null && nullToAbsent ? const Value.absent() : Value(statementDay),
      dueDay: dueDay == null && nullToAbsent ? const Value.absent() : Value(dueDay),
      lastStatementPaise: lastStatementPaise == null && nullToAbsent ? const Value.absent() : Value(lastStatementPaise),
      lastMinDuePaise: lastMinDuePaise == null && nullToAbsent ? const Value.absent() : Value(lastMinDuePaise),
      lastStatementAt: lastStatementAt == null && nullToAbsent ? const Value.absent() : Value(lastStatementAt),
      lastDueDate: lastDueDate == null && nullToAbsent ? const Value.absent() : Value(lastDueDate),
      billPaidAt: billPaidAt == null && nullToAbsent ? const Value.absent() : Value(billPaidAt),
      updatedAt: Value(updatedAt),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory CardDetail.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CardDetail(
      id: serializer.fromJson<int>(json['id']),
      accountId: serializer.fromJson<int>(json['accountId']),
      creditLimitPaise: serializer.fromJson<int?>(json['creditLimitPaise']),
      statementDay: serializer.fromJson<int?>(json['statementDay']),
      dueDay: serializer.fromJson<int?>(json['dueDay']),
      lastStatementPaise: serializer.fromJson<int?>(json['lastStatementPaise']),
      lastMinDuePaise: serializer.fromJson<int?>(json['lastMinDuePaise']),
      lastStatementAt: serializer.fromJson<DateTime?>(json['lastStatementAt']),
      lastDueDate: serializer.fromJson<DateTime?>(json['lastDueDate']),
      billPaidAt: serializer.fromJson<DateTime?>(json['billPaidAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'accountId': serializer.toJson<int>(accountId),
      'creditLimitPaise': serializer.toJson<int?>(creditLimitPaise),
      'statementDay': serializer.toJson<int?>(statementDay),
      'dueDay': serializer.toJson<int?>(dueDay),
      'lastStatementPaise': serializer.toJson<int?>(lastStatementPaise),
      'lastMinDuePaise': serializer.toJson<int?>(lastMinDuePaise),
      'lastStatementAt': serializer.toJson<DateTime?>(lastStatementAt),
      'lastDueDate': serializer.toJson<DateTime?>(lastDueDate),
      'billPaidAt': serializer.toJson<DateTime?>(billPaidAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  CardDetail copyWith({
    int? id,
    int? accountId,
    Value<int?> creditLimitPaise = const Value.absent(),
    Value<int?> statementDay = const Value.absent(),
    Value<int?> dueDay = const Value.absent(),
    Value<int?> lastStatementPaise = const Value.absent(),
    Value<int?> lastMinDuePaise = const Value.absent(),
    Value<DateTime?> lastStatementAt = const Value.absent(),
    Value<DateTime?> lastDueDate = const Value.absent(),
    Value<DateTime?> billPaidAt = const Value.absent(),
    DateTime? updatedAt,
    Value<String?> uid = const Value.absent(),
  }) => CardDetail(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    creditLimitPaise: creditLimitPaise.present ? creditLimitPaise.value : this.creditLimitPaise,
    statementDay: statementDay.present ? statementDay.value : this.statementDay,
    dueDay: dueDay.present ? dueDay.value : this.dueDay,
    lastStatementPaise: lastStatementPaise.present ? lastStatementPaise.value : this.lastStatementPaise,
    lastMinDuePaise: lastMinDuePaise.present ? lastMinDuePaise.value : this.lastMinDuePaise,
    lastStatementAt: lastStatementAt.present ? lastStatementAt.value : this.lastStatementAt,
    lastDueDate: lastDueDate.present ? lastDueDate.value : this.lastDueDate,
    billPaidAt: billPaidAt.present ? billPaidAt.value : this.billPaidAt,
    updatedAt: updatedAt ?? this.updatedAt,
    uid: uid.present ? uid.value : this.uid,
  );
  CardDetail copyWithCompanion(CardDetailsCompanion data) {
    return CardDetail(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      creditLimitPaise: data.creditLimitPaise.present ? data.creditLimitPaise.value : this.creditLimitPaise,
      statementDay: data.statementDay.present ? data.statementDay.value : this.statementDay,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      lastStatementPaise: data.lastStatementPaise.present ? data.lastStatementPaise.value : this.lastStatementPaise,
      lastMinDuePaise: data.lastMinDuePaise.present ? data.lastMinDuePaise.value : this.lastMinDuePaise,
      lastStatementAt: data.lastStatementAt.present ? data.lastStatementAt.value : this.lastStatementAt,
      lastDueDate: data.lastDueDate.present ? data.lastDueDate.value : this.lastDueDate,
      billPaidAt: data.billPaidAt.present ? data.billPaidAt.value : this.billPaidAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CardDetail(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('creditLimitPaise: $creditLimitPaise, ')
          ..write('statementDay: $statementDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('lastStatementPaise: $lastStatementPaise, ')
          ..write('lastMinDuePaise: $lastMinDuePaise, ')
          ..write('lastStatementAt: $lastStatementAt, ')
          ..write('lastDueDate: $lastDueDate, ')
          ..write('billPaidAt: $billPaidAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    creditLimitPaise,
    statementDay,
    dueDay,
    lastStatementPaise,
    lastMinDuePaise,
    lastStatementAt,
    lastDueDate,
    billPaidAt,
    updatedAt,
    uid,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CardDetail &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.creditLimitPaise == this.creditLimitPaise &&
          other.statementDay == this.statementDay &&
          other.dueDay == this.dueDay &&
          other.lastStatementPaise == this.lastStatementPaise &&
          other.lastMinDuePaise == this.lastMinDuePaise &&
          other.lastStatementAt == this.lastStatementAt &&
          other.lastDueDate == this.lastDueDate &&
          other.billPaidAt == this.billPaidAt &&
          other.updatedAt == this.updatedAt &&
          other.uid == this.uid);
}

class CardDetailsCompanion extends UpdateCompanion<CardDetail> {
  final Value<int> id;
  final Value<int> accountId;
  final Value<int?> creditLimitPaise;
  final Value<int?> statementDay;
  final Value<int?> dueDay;
  final Value<int?> lastStatementPaise;
  final Value<int?> lastMinDuePaise;
  final Value<DateTime?> lastStatementAt;
  final Value<DateTime?> lastDueDate;
  final Value<DateTime?> billPaidAt;
  final Value<DateTime> updatedAt;
  final Value<String?> uid;
  const CardDetailsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.creditLimitPaise = const Value.absent(),
    this.statementDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.lastStatementPaise = const Value.absent(),
    this.lastMinDuePaise = const Value.absent(),
    this.lastStatementAt = const Value.absent(),
    this.lastDueDate = const Value.absent(),
    this.billPaidAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.uid = const Value.absent(),
  });
  CardDetailsCompanion.insert({
    this.id = const Value.absent(),
    required int accountId,
    this.creditLimitPaise = const Value.absent(),
    this.statementDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.lastStatementPaise = const Value.absent(),
    this.lastMinDuePaise = const Value.absent(),
    this.lastStatementAt = const Value.absent(),
    this.lastDueDate = const Value.absent(),
    this.billPaidAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.uid = const Value.absent(),
  }) : accountId = Value(accountId);
  static Insertable<CardDetail> custom({
    Expression<int>? id,
    Expression<int>? accountId,
    Expression<int>? creditLimitPaise,
    Expression<int>? statementDay,
    Expression<int>? dueDay,
    Expression<int>? lastStatementPaise,
    Expression<int>? lastMinDuePaise,
    Expression<DateTime>? lastStatementAt,
    Expression<DateTime>? lastDueDate,
    Expression<DateTime>? billPaidAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (creditLimitPaise != null) 'credit_limit_paise': creditLimitPaise,
      if (statementDay != null) 'statement_day': statementDay,
      if (dueDay != null) 'due_day': dueDay,
      if (lastStatementPaise != null) 'last_statement_paise': lastStatementPaise,
      if (lastMinDuePaise != null) 'last_min_due_paise': lastMinDuePaise,
      if (lastStatementAt != null) 'last_statement_at': lastStatementAt,
      if (lastDueDate != null) 'last_due_date': lastDueDate,
      if (billPaidAt != null) 'bill_paid_at': billPaidAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (uid != null) 'uid': uid,
    });
  }

  CardDetailsCompanion copyWith({
    Value<int>? id,
    Value<int>? accountId,
    Value<int?>? creditLimitPaise,
    Value<int?>? statementDay,
    Value<int?>? dueDay,
    Value<int?>? lastStatementPaise,
    Value<int?>? lastMinDuePaise,
    Value<DateTime?>? lastStatementAt,
    Value<DateTime?>? lastDueDate,
    Value<DateTime?>? billPaidAt,
    Value<DateTime>? updatedAt,
    Value<String?>? uid,
  }) {
    return CardDetailsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      creditLimitPaise: creditLimitPaise ?? this.creditLimitPaise,
      statementDay: statementDay ?? this.statementDay,
      dueDay: dueDay ?? this.dueDay,
      lastStatementPaise: lastStatementPaise ?? this.lastStatementPaise,
      lastMinDuePaise: lastMinDuePaise ?? this.lastMinDuePaise,
      lastStatementAt: lastStatementAt ?? this.lastStatementAt,
      lastDueDate: lastDueDate ?? this.lastDueDate,
      billPaidAt: billPaidAt ?? this.billPaidAt,
      updatedAt: updatedAt ?? this.updatedAt,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (creditLimitPaise.present) {
      map['credit_limit_paise'] = Variable<int>(creditLimitPaise.value);
    }
    if (statementDay.present) {
      map['statement_day'] = Variable<int>(statementDay.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<int>(dueDay.value);
    }
    if (lastStatementPaise.present) {
      map['last_statement_paise'] = Variable<int>(lastStatementPaise.value);
    }
    if (lastMinDuePaise.present) {
      map['last_min_due_paise'] = Variable<int>(lastMinDuePaise.value);
    }
    if (lastStatementAt.present) {
      map['last_statement_at'] = Variable<DateTime>(lastStatementAt.value);
    }
    if (lastDueDate.present) {
      map['last_due_date'] = Variable<DateTime>(lastDueDate.value);
    }
    if (billPaidAt.present) {
      map['bill_paid_at'] = Variable<DateTime>(billPaidAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardDetailsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('creditLimitPaise: $creditLimitPaise, ')
          ..write('statementDay: $statementDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('lastStatementPaise: $lastStatementPaise, ')
          ..write('lastMinDuePaise: $lastMinDuePaise, ')
          ..write('lastStatementAt: $lastStatementAt, ')
          ..write('lastDueDate: $lastDueDate, ')
          ..write('billPaidAt: $billPaidAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

class $BalanceSnapshotsTable extends BalanceSnapshots with TableInfo<$BalanceSnapshotsTable, BalanceSnapshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BalanceSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES bank_accounts (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _balancePaiseMeta = const VerificationMeta('balancePaise');
  @override
  late final GeneratedColumn<int> balancePaise = GeneratedColumn<int>(
    'balance_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('balance'),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('sms'),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  @override
  List<GeneratedColumn> get $columns => [id, accountId, balancePaise, kind, at, source, uid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'balance_snapshots';
  @override
  VerificationContext validateIntegrity(Insertable<BalanceSnapshot> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('balance_paise')) {
      context.handle(_balancePaiseMeta, balancePaise.isAcceptableOrUnknown(data['balance_paise']!, _balancePaiseMeta));
    } else if (isInserting) {
      context.missing(_balancePaiseMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(_uidMeta, uid.isAcceptableOrUnknown(data['uid']!, _uidMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BalanceSnapshot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BalanceSnapshot(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}account_id'])!,
      balancePaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}balance_paise'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      uid: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}uid']),
    );
  }

  @override
  $BalanceSnapshotsTable createAlias(String alias) {
    return $BalanceSnapshotsTable(attachedDatabase, alias);
  }
}

class BalanceSnapshot extends DataClass implements Insertable<BalanceSnapshot> {
  final int id;
  final int accountId;
  final int balancePaise;
  final String kind;
  final DateTime at;
  final String source;

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  final String? uid;
  const BalanceSnapshot({
    required this.id,
    required this.accountId,
    required this.balancePaise,
    required this.kind,
    required this.at,
    required this.source,
    this.uid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['account_id'] = Variable<int>(accountId);
    map['balance_paise'] = Variable<int>(balancePaise);
    map['kind'] = Variable<String>(kind);
    map['at'] = Variable<DateTime>(at);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    return map;
  }

  BalanceSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return BalanceSnapshotsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      balancePaise: Value(balancePaise),
      kind: Value(kind),
      at: Value(at),
      source: Value(source),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
    );
  }

  factory BalanceSnapshot.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BalanceSnapshot(
      id: serializer.fromJson<int>(json['id']),
      accountId: serializer.fromJson<int>(json['accountId']),
      balancePaise: serializer.fromJson<int>(json['balancePaise']),
      kind: serializer.fromJson<String>(json['kind']),
      at: serializer.fromJson<DateTime>(json['at']),
      source: serializer.fromJson<String>(json['source']),
      uid: serializer.fromJson<String?>(json['uid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'accountId': serializer.toJson<int>(accountId),
      'balancePaise': serializer.toJson<int>(balancePaise),
      'kind': serializer.toJson<String>(kind),
      'at': serializer.toJson<DateTime>(at),
      'source': serializer.toJson<String>(source),
      'uid': serializer.toJson<String?>(uid),
    };
  }

  BalanceSnapshot copyWith({
    int? id,
    int? accountId,
    int? balancePaise,
    String? kind,
    DateTime? at,
    String? source,
    Value<String?> uid = const Value.absent(),
  }) => BalanceSnapshot(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    balancePaise: balancePaise ?? this.balancePaise,
    kind: kind ?? this.kind,
    at: at ?? this.at,
    source: source ?? this.source,
    uid: uid.present ? uid.value : this.uid,
  );
  BalanceSnapshot copyWithCompanion(BalanceSnapshotsCompanion data) {
    return BalanceSnapshot(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      balancePaise: data.balancePaise.present ? data.balancePaise.value : this.balancePaise,
      kind: data.kind.present ? data.kind.value : this.kind,
      at: data.at.present ? data.at.value : this.at,
      source: data.source.present ? data.source.value : this.source,
      uid: data.uid.present ? data.uid.value : this.uid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BalanceSnapshot(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('balancePaise: $balancePaise, ')
          ..write('kind: $kind, ')
          ..write('at: $at, ')
          ..write('source: $source, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, accountId, balancePaise, kind, at, source, uid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BalanceSnapshot &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.balancePaise == this.balancePaise &&
          other.kind == this.kind &&
          other.at == this.at &&
          other.source == this.source &&
          other.uid == this.uid);
}

class BalanceSnapshotsCompanion extends UpdateCompanion<BalanceSnapshot> {
  final Value<int> id;
  final Value<int> accountId;
  final Value<int> balancePaise;
  final Value<String> kind;
  final Value<DateTime> at;
  final Value<String> source;
  final Value<String?> uid;
  const BalanceSnapshotsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.balancePaise = const Value.absent(),
    this.kind = const Value.absent(),
    this.at = const Value.absent(),
    this.source = const Value.absent(),
    this.uid = const Value.absent(),
  });
  BalanceSnapshotsCompanion.insert({
    this.id = const Value.absent(),
    required int accountId,
    required int balancePaise,
    this.kind = const Value.absent(),
    required DateTime at,
    this.source = const Value.absent(),
    this.uid = const Value.absent(),
  }) : accountId = Value(accountId),
       balancePaise = Value(balancePaise),
       at = Value(at);
  static Insertable<BalanceSnapshot> custom({
    Expression<int>? id,
    Expression<int>? accountId,
    Expression<int>? balancePaise,
    Expression<String>? kind,
    Expression<DateTime>? at,
    Expression<String>? source,
    Expression<String>? uid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (balancePaise != null) 'balance_paise': balancePaise,
      if (kind != null) 'kind': kind,
      if (at != null) 'at': at,
      if (source != null) 'source': source,
      if (uid != null) 'uid': uid,
    });
  }

  BalanceSnapshotsCompanion copyWith({
    Value<int>? id,
    Value<int>? accountId,
    Value<int>? balancePaise,
    Value<String>? kind,
    Value<DateTime>? at,
    Value<String>? source,
    Value<String?>? uid,
  }) {
    return BalanceSnapshotsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      balancePaise: balancePaise ?? this.balancePaise,
      kind: kind ?? this.kind,
      at: at ?? this.at,
      source: source ?? this.source,
      uid: uid ?? this.uid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (balancePaise.present) {
      map['balance_paise'] = Variable<int>(balancePaise.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BalanceSnapshotsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('balancePaise: $balancePaise, ')
          ..write('kind: $kind, ')
          ..write('at: $at, ')
          ..write('source: $source, ')
          ..write('uid: $uid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BankAccountsTable bankAccounts = $BankAccountsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $MerchantsTable merchants = $MerchantsTable(this);
  late final $MerchantAliasesTable merchantAliases = $MerchantAliasesTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $TransactionSplitsTable transactionSplits = $TransactionSplitsTable(this);
  late final $KhataContactsTable khataContacts = $KhataContactsTable(this);
  late final $KhataEntriesTable khataEntries = $KhataEntriesTable(this);
  late final $KhataAdjustmentsTable khataAdjustments = $KhataAdjustmentsTable(this);
  late final $SettlementsTable settlements = $SettlementsTable(this);
  late final $AttachmentsTable attachments = $AttachmentsTable(this);
  late final $BudgetsTable budgets = $BudgetsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $NotificationEventsTable notificationEvents = $NotificationEventsTable(this);
  late final $ImportJobsTable importJobs = $ImportJobsTable(this);
  late final $AuditLogsTable auditLogs = $AuditLogsTable(this);
  late final $CardDetailsTable cardDetails = $CardDetailsTable(this);
  late final $BalanceSnapshotsTable balanceSnapshots = $BalanceSnapshotsTable(this);
  late final Index uxBankAccountsUid = Index(
    'ux_bank_accounts_uid',
    'CREATE UNIQUE INDEX ux_bank_accounts_uid ON bank_accounts (uid)',
  );
  late final Index uxCategoriesUid = Index(
    'ux_categories_uid',
    'CREATE UNIQUE INDEX ux_categories_uid ON categories (uid)',
  );
  late final Index uxMerchantsUid = Index(
    'ux_merchants_uid',
    'CREATE UNIQUE INDEX ux_merchants_uid ON merchants (uid)',
  );
  late final Index uxMerchantAliasesUid = Index(
    'ux_merchant_aliases_uid',
    'CREATE UNIQUE INDEX ux_merchant_aliases_uid ON merchant_aliases (uid)',
  );
  late final Index idxTxnOccurred = Index(
    'idx_txn_occurred',
    'CREATE INDEX idx_txn_occurred ON transactions (occurred_at)',
  );
  late final Index idxTxnAccount = Index(
    'idx_txn_account',
    'CREATE INDEX idx_txn_account ON transactions (account_id)',
  );
  late final Index idxTxnReference = Index(
    'idx_txn_reference',
    'CREATE INDEX idx_txn_reference ON transactions (reference)',
  );
  late final Index idxTxnMerchant = Index(
    'idx_txn_merchant',
    'CREATE INDEX idx_txn_merchant ON transactions (merchant_id)',
  );
  late final Index idxTxnCategory = Index(
    'idx_txn_category',
    'CREATE INDEX idx_txn_category ON transactions (category_id)',
  );
  late final Index uxTransactionsUid = Index(
    'ux_transactions_uid',
    'CREATE UNIQUE INDEX ux_transactions_uid ON transactions (uid)',
  );
  late final Index uxTransactionSplitsUid = Index(
    'ux_transaction_splits_uid',
    'CREATE UNIQUE INDEX ux_transaction_splits_uid ON transaction_splits (uid)',
  );
  late final Index uxKhataContactsUid = Index(
    'ux_khata_contacts_uid',
    'CREATE UNIQUE INDEX ux_khata_contacts_uid ON khata_contacts (uid)',
  );
  late final Index idxKhataEntryContact = Index(
    'idx_khata_entry_contact',
    'CREATE INDEX idx_khata_entry_contact ON khata_entries (contact_id)',
  );
  late final Index uxKhataEntriesUid = Index(
    'ux_khata_entries_uid',
    'CREATE UNIQUE INDEX ux_khata_entries_uid ON khata_entries (uid)',
  );
  late final Index idxKhataAdjContact = Index(
    'idx_khata_adj_contact',
    'CREATE INDEX idx_khata_adj_contact ON khata_adjustments (contact_id)',
  );
  late final Index uxKhataAdjustmentsUid = Index(
    'ux_khata_adjustments_uid',
    'CREATE UNIQUE INDEX ux_khata_adjustments_uid ON khata_adjustments (uid)',
  );
  late final Index uxSettlementsUid = Index(
    'ux_settlements_uid',
    'CREATE UNIQUE INDEX ux_settlements_uid ON settlements (uid)',
  );
  late final Index idxAttachmentOwner = Index(
    'idx_attachment_owner',
    'CREATE INDEX idx_attachment_owner ON attachments (owner_type, owner_id)',
  );
  late final Index uxAttachmentsUid = Index(
    'ux_attachments_uid',
    'CREATE UNIQUE INDEX ux_attachments_uid ON attachments (uid)',
  );
  late final Index uxBudgetsUid = Index('ux_budgets_uid', 'CREATE UNIQUE INDEX ux_budgets_uid ON budgets (uid)');
  late final Index idxAuditEntity = Index(
    'idx_audit_entity',
    'CREATE INDEX idx_audit_entity ON audit_logs (entity_type, entity_id)',
  );
  late final Index uxCardDetailsUid = Index(
    'ux_card_details_uid',
    'CREATE UNIQUE INDEX ux_card_details_uid ON card_details (uid)',
  );
  late final Index idxBalanceSnapshotAccount = Index(
    'idx_balance_snapshot_account',
    'CREATE INDEX idx_balance_snapshot_account ON balance_snapshots (account_id, at)',
  );
  late final Index uxBalanceSnapshotsUid = Index(
    'ux_balance_snapshots_uid',
    'CREATE UNIQUE INDEX ux_balance_snapshots_uid ON balance_snapshots (uid)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    bankAccounts,
    categories,
    merchants,
    merchantAliases,
    transactions,
    transactionSplits,
    khataContacts,
    khataEntries,
    khataAdjustments,
    settlements,
    attachments,
    budgets,
    appSettings,
    notificationEvents,
    importJobs,
    auditLogs,
    cardDetails,
    balanceSnapshots,
    uxBankAccountsUid,
    uxCategoriesUid,
    uxMerchantsUid,
    uxMerchantAliasesUid,
    idxTxnOccurred,
    idxTxnAccount,
    idxTxnReference,
    idxTxnMerchant,
    idxTxnCategory,
    uxTransactionsUid,
    uxTransactionSplitsUid,
    uxKhataContactsUid,
    idxKhataEntryContact,
    uxKhataEntriesUid,
    idxKhataAdjContact,
    uxKhataAdjustmentsUid,
    uxSettlementsUid,
    idxAttachmentOwner,
    uxAttachmentsUid,
    uxBudgetsUid,
    idxAuditEntity,
    uxCardDetailsUid,
    idxBalanceSnapshotAccount,
    uxBalanceSnapshotsUid,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('categories', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('merchants', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('merchants', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('merchant_aliases', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('merchants', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('transactions', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('categories', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('transactions', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('transactions', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('transaction_splits', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('categories', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('transaction_splits', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('khata_contacts', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('khata_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('transactions', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('khata_entries', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('khata_contacts', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('khata_adjustments', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('khata_entries', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('khata_adjustments', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('khata_contacts', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('settlements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('khata_entries', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('settlements', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('categories', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('budgets', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('transactions', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('notification_events', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('bank_accounts', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('card_details', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('bank_accounts', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('balance_snapshots', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$BankAccountsTableCreateCompanionBuilder =
    BankAccountsCompanion Function({
      Value<int> id,
      required String bankName,
      required String nickname,
      Value<String?> suffix,
      required String accountType,
      Value<int> openingBalancePaise,
      Value<String> currency,
      Value<bool> isActive,
      Value<int?> colorValue,
      Value<DateTime> createdAt,
      Value<bool> needsConfirm,
      Value<String?> ownerName,
      Value<bool> followBankBalance,
      Value<String?> uid,
    });
typedef $$BankAccountsTableUpdateCompanionBuilder =
    BankAccountsCompanion Function({
      Value<int> id,
      Value<String> bankName,
      Value<String> nickname,
      Value<String?> suffix,
      Value<String> accountType,
      Value<int> openingBalancePaise,
      Value<String> currency,
      Value<bool> isActive,
      Value<int?> colorValue,
      Value<DateTime> createdAt,
      Value<bool> needsConfirm,
      Value<String?> ownerName,
      Value<bool> followBankBalance,
      Value<String?> uid,
    });

final class $$BankAccountsTableReferences extends BaseReferences<_$AppDatabase, $BankAccountsTable, BankAccount> {
  $$BankAccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionsTable, List<TxnRow>> _transactionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.transactions, aliasName: 'bank_accounts__id__transactions__account_id');

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$CardDetailsTable, List<CardDetail>> _cardDetailsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.cardDetails, aliasName: 'bank_accounts__id__card_details__account_id');

  $$CardDetailsTableProcessedTableManager get cardDetailsRefs {
    final manager = $$CardDetailsTableTableManager(
      $_db,
      $_db.cardDetails,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_cardDetailsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BalanceSnapshotsTable, List<BalanceSnapshot>> _balanceSnapshotsRefsTable(
    _$AppDatabase db,
  ) =>
      MultiTypedResultKey.fromTable(db.balanceSnapshots, aliasName: 'bank_accounts__id__balance_snapshots__account_id');

  $$BalanceSnapshotsTableProcessedTableManager get balanceSnapshotsRefs {
    final manager = $$BalanceSnapshotsTableTableManager(
      $_db,
      $_db.balanceSnapshots,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_balanceSnapshotsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$BankAccountsTableFilterComposer extends Composer<_$AppDatabase, $BankAccountsTable> {
  $$BankAccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bankName =>
      $composableBuilder(column: $table.bankName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get suffix =>
      $composableBuilder(column: $table.suffix, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountType =>
      $composableBuilder(column: $table.accountType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get openingBalancePaise =>
      $composableBuilder(column: $table.openingBalancePaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue =>
      $composableBuilder(column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get needsConfirm =>
      $composableBuilder(column: $table.needsConfirm, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ownerName =>
      $composableBuilder(column: $table.ownerName, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get followBankBalance =>
      $composableBuilder(column: $table.followBankBalance, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  Expression<bool> transactionsRefs(Expression<bool> Function($$TransactionsTableFilterComposer f) f) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> cardDetailsRefs(Expression<bool> Function($$CardDetailsTableFilterComposer f) f) {
    final $$CardDetailsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cardDetails,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardDetailsTableFilterComposer(
            $db: $db,
            $table: $db.cardDetails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> balanceSnapshotsRefs(Expression<bool> Function($$BalanceSnapshotsTableFilterComposer f) f) {
    final $$BalanceSnapshotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.balanceSnapshots,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BalanceSnapshotsTableFilterComposer(
            $db: $db,
            $table: $db.balanceSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BankAccountsTableOrderingComposer extends Composer<_$AppDatabase, $BankAccountsTable> {
  $$BankAccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bankName =>
      $composableBuilder(column: $table.bankName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get suffix =>
      $composableBuilder(column: $table.suffix, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountType =>
      $composableBuilder(column: $table.accountType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get openingBalancePaise =>
      $composableBuilder(column: $table.openingBalancePaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue =>
      $composableBuilder(column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get needsConfirm =>
      $composableBuilder(column: $table.needsConfirm, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ownerName =>
      $composableBuilder(column: $table.ownerName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get followBankBalance =>
      $composableBuilder(column: $table.followBankBalance, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));
}

class $$BankAccountsTableAnnotationComposer extends Composer<_$AppDatabase, $BankAccountsTable> {
  $$BankAccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get bankName => $composableBuilder(column: $table.bankName, builder: (column) => column);

  GeneratedColumn<String> get nickname => $composableBuilder(column: $table.nickname, builder: (column) => column);

  GeneratedColumn<String> get suffix => $composableBuilder(column: $table.suffix, builder: (column) => column);

  GeneratedColumn<String> get accountType =>
      $composableBuilder(column: $table.accountType, builder: (column) => column);

  GeneratedColumn<int> get openingBalancePaise =>
      $composableBuilder(column: $table.openingBalancePaise, builder: (column) => column);

  GeneratedColumn<String> get currency => $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<bool> get isActive => $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get needsConfirm =>
      $composableBuilder(column: $table.needsConfirm, builder: (column) => column);

  GeneratedColumn<String> get ownerName => $composableBuilder(column: $table.ownerName, builder: (column) => column);

  GeneratedColumn<bool> get followBankBalance =>
      $composableBuilder(column: $table.followBankBalance, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  Expression<T> transactionsRefs<T extends Object>(Expression<T> Function($$TransactionsTableAnnotationComposer a) f) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> cardDetailsRefs<T extends Object>(Expression<T> Function($$CardDetailsTableAnnotationComposer a) f) {
    final $$CardDetailsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cardDetails,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardDetailsTableAnnotationComposer(
            $db: $db,
            $table: $db.cardDetails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> balanceSnapshotsRefs<T extends Object>(
    Expression<T> Function($$BalanceSnapshotsTableAnnotationComposer a) f,
  ) {
    final $$BalanceSnapshotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.balanceSnapshots,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BalanceSnapshotsTableAnnotationComposer(
            $db: $db,
            $table: $db.balanceSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BankAccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BankAccountsTable,
          BankAccount,
          $$BankAccountsTableFilterComposer,
          $$BankAccountsTableOrderingComposer,
          $$BankAccountsTableAnnotationComposer,
          $$BankAccountsTableCreateCompanionBuilder,
          $$BankAccountsTableUpdateCompanionBuilder,
          (BankAccount, $$BankAccountsTableReferences),
          BankAccount,
          PrefetchHooks Function({bool transactionsRefs, bool cardDetailsRefs, bool balanceSnapshotsRefs})
        > {
  $$BankAccountsTableTableManager(_$AppDatabase db, $BankAccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BankAccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BankAccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BankAccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> bankName = const Value.absent(),
                Value<String> nickname = const Value.absent(),
                Value<String?> suffix = const Value.absent(),
                Value<String> accountType = const Value.absent(),
                Value<int> openingBalancePaise = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int?> colorValue = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> needsConfirm = const Value.absent(),
                Value<String?> ownerName = const Value.absent(),
                Value<bool> followBankBalance = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => BankAccountsCompanion(
                id: id,
                bankName: bankName,
                nickname: nickname,
                suffix: suffix,
                accountType: accountType,
                openingBalancePaise: openingBalancePaise,
                currency: currency,
                isActive: isActive,
                colorValue: colorValue,
                createdAt: createdAt,
                needsConfirm: needsConfirm,
                ownerName: ownerName,
                followBankBalance: followBankBalance,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String bankName,
                required String nickname,
                Value<String?> suffix = const Value.absent(),
                required String accountType,
                Value<int> openingBalancePaise = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int?> colorValue = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> needsConfirm = const Value.absent(),
                Value<String?> ownerName = const Value.absent(),
                Value<bool> followBankBalance = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => BankAccountsCompanion.insert(
                id: id,
                bankName: bankName,
                nickname: nickname,
                suffix: suffix,
                accountType: accountType,
                openingBalancePaise: openingBalancePaise,
                currency: currency,
                isActive: isActive,
                colorValue: colorValue,
                createdAt: createdAt,
                needsConfirm: needsConfirm,
                ownerName: ownerName,
                followBankBalance: followBankBalance,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$BankAccountsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({transactionsRefs = false, cardDetailsRefs = false, balanceSnapshotsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (transactionsRefs) db.transactions,
                if (cardDetailsRefs) db.cardDetails,
                if (balanceSnapshotsRefs) db.balanceSnapshots,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (transactionsRefs)
                    await $_getPrefetchedData<BankAccount, $BankAccountsTable, TxnRow>(
                      currentTable: table,
                      referencedTable: $$BankAccountsTableReferences._transactionsRefsTable(db),
                      managerFromTypedResult: (p0) => $$BankAccountsTableReferences(db, table, p0).transactionsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.accountId == item.id),
                      typedResults: items,
                    ),
                  if (cardDetailsRefs)
                    await $_getPrefetchedData<BankAccount, $BankAccountsTable, CardDetail>(
                      currentTable: table,
                      referencedTable: $$BankAccountsTableReferences._cardDetailsRefsTable(db),
                      managerFromTypedResult: (p0) => $$BankAccountsTableReferences(db, table, p0).cardDetailsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.accountId == item.id),
                      typedResults: items,
                    ),
                  if (balanceSnapshotsRefs)
                    await $_getPrefetchedData<BankAccount, $BankAccountsTable, BalanceSnapshot>(
                      currentTable: table,
                      referencedTable: $$BankAccountsTableReferences._balanceSnapshotsRefsTable(db),
                      managerFromTypedResult: (p0) => $$BankAccountsTableReferences(db, table, p0).balanceSnapshotsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.accountId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$BankAccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BankAccountsTable,
      BankAccount,
      $$BankAccountsTableFilterComposer,
      $$BankAccountsTableOrderingComposer,
      $$BankAccountsTableAnnotationComposer,
      $$BankAccountsTableCreateCompanionBuilder,
      $$BankAccountsTableUpdateCompanionBuilder,
      (BankAccount, $$BankAccountsTableReferences),
      BankAccount,
      PrefetchHooks Function({bool transactionsRefs, bool cardDetailsRefs, bool balanceSnapshotsRefs})
    >;
typedef $$CategoriesTableCreateCompanionBuilder =
    CategoriesCompanion Function({
      Value<int> id,
      required String name,
      required int iconCode,
      required int colorValue,
      Value<String> kind,
      Value<bool> isSystem,
      Value<int> sortOrder,
      Value<String?> uid,
    });
typedef $$CategoriesTableUpdateCompanionBuilder =
    CategoriesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> iconCode,
      Value<int> colorValue,
      Value<String> kind,
      Value<bool> isSystem,
      Value<int> sortOrder,
      Value<String?> uid,
    });

final class $$CategoriesTableReferences extends BaseReferences<_$AppDatabase, $CategoriesTable, Category> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$MerchantsTable, List<Merchant>> _merchantsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.merchants, aliasName: 'categories__id__merchants__category_id');

  $$MerchantsTableProcessedTableManager get merchantsRefs {
    final manager = $$MerchantsTableTableManager(
      $_db,
      $_db.merchants,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_merchantsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TransactionsTable, List<TxnRow>> _transactionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.transactions, aliasName: 'categories__id__transactions__category_id');

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TransactionSplitsTable, List<TxnSplit>> _transactionSplitsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.transactionSplits, aliasName: 'categories__id__transaction_splits__category_id');

  $$TransactionSplitsTableProcessedTableManager get transactionSplitsRefs {
    final manager = $$TransactionSplitsTableTableManager(
      $_db,
      $_db.transactionSplits,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionSplitsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BudgetsTable, List<Budget>> _budgetsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.budgets, aliasName: 'categories__id__budgets__category_id');

  $$BudgetsTableProcessedTableManager get budgetsRefs {
    final manager = $$BudgetsTableTableManager(
      $_db,
      $_db.budgets,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_budgetsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CategoriesTableFilterComposer extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get iconCode =>
      $composableBuilder(column: $table.iconCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue =>
      $composableBuilder(column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSystem =>
      $composableBuilder(column: $table.isSystem, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  Expression<bool> merchantsRefs(Expression<bool> Function($$MerchantsTableFilterComposer f) f) {
    final $$MerchantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantsTableFilterComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(Expression<bool> Function($$TransactionsTableFilterComposer f) f) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionSplitsRefs(Expression<bool> Function($$TransactionSplitsTableFilterComposer f) f) {
    final $$TransactionSplitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSplits,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionSplitsTableFilterComposer(
            $db: $db,
            $table: $db.transactionSplits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> budgetsRefs(Expression<bool> Function($$BudgetsTableFilterComposer f) f) {
    final $$BudgetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.budgets,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BudgetsTableFilterComposer(
            $db: $db,
            $table: $db.budgets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get iconCode =>
      $composableBuilder(column: $table.iconCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue =>
      $composableBuilder(column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSystem =>
      $composableBuilder(column: $table.isSystem, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));
}

class $$CategoriesTableAnnotationComposer extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get iconCode => $composableBuilder(column: $table.iconCode, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<bool> get isSystem => $composableBuilder(column: $table.isSystem, builder: (column) => column);

  GeneratedColumn<int> get sortOrder => $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  Expression<T> merchantsRefs<T extends Object>(Expression<T> Function($$MerchantsTableAnnotationComposer a) f) {
    final $$MerchantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantsTableAnnotationComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(Expression<T> Function($$TransactionsTableAnnotationComposer a) f) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionSplitsRefs<T extends Object>(
    Expression<T> Function($$TransactionSplitsTableAnnotationComposer a) f,
  ) {
    final $$TransactionSplitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSplits,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionSplitsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactionSplits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> budgetsRefs<T extends Object>(Expression<T> Function($$BudgetsTableAnnotationComposer a) f) {
    final $$BudgetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.budgets,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BudgetsTableAnnotationComposer(
            $db: $db,
            $table: $db.budgets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          Category,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Category, $$CategoriesTableReferences),
          Category,
          PrefetchHooks Function({
            bool merchantsRefs,
            bool transactionsRefs,
            bool transactionSplitsRefs,
            bool budgetsRefs,
          })
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> iconCode = const Value.absent(),
                Value<int> colorValue = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<bool> isSystem = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                iconCode: iconCode,
                colorValue: colorValue,
                kind: kind,
                isSystem: isSystem,
                sortOrder: sortOrder,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int iconCode,
                required int colorValue,
                Value<String> kind = const Value.absent(),
                Value<bool> isSystem = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                iconCode: iconCode,
                colorValue: colorValue,
                kind: kind,
                isSystem: isSystem,
                sortOrder: sortOrder,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$CategoriesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback:
              ({merchantsRefs = false, transactionsRefs = false, transactionSplitsRefs = false, budgetsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (merchantsRefs) db.merchants,
                    if (transactionsRefs) db.transactions,
                    if (transactionSplitsRefs) db.transactionSplits,
                    if (budgetsRefs) db.budgets,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (merchantsRefs)
                        await $_getPrefetchedData<Category, $CategoriesTable, Merchant>(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences._merchantsRefsTable(db),
                          managerFromTypedResult: (p0) => $$CategoriesTableReferences(db, table, p0).merchantsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.categoryId == item.id),
                          typedResults: items,
                        ),
                      if (transactionsRefs)
                        await $_getPrefetchedData<Category, $CategoriesTable, TxnRow>(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) => $$CategoriesTableReferences(db, table, p0).transactionsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.categoryId == item.id),
                          typedResults: items,
                        ),
                      if (transactionSplitsRefs)
                        await $_getPrefetchedData<Category, $CategoriesTable, TxnSplit>(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences._transactionSplitsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(db, table, p0).transactionSplitsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.categoryId == item.id),
                          typedResults: items,
                        ),
                      if (budgetsRefs)
                        await $_getPrefetchedData<Category, $CategoriesTable, Budget>(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences._budgetsRefsTable(db),
                          managerFromTypedResult: (p0) => $$CategoriesTableReferences(db, table, p0).budgetsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.categoryId == item.id),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      Category,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Category, $$CategoriesTableReferences),
      Category,
      PrefetchHooks Function({bool merchantsRefs, bool transactionsRefs, bool transactionSplitsRefs, bool budgetsRefs})
    >;
typedef $$MerchantsTableCreateCompanionBuilder =
    MerchantsCompanion Function({
      Value<int> id,
      required String displayName,
      required String normalizedKey,
      Value<int?> categoryId,
      Value<String?> upiId,
      Value<String?> notes,
      Value<int> txnCount,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> uid,
    });
typedef $$MerchantsTableUpdateCompanionBuilder =
    MerchantsCompanion Function({
      Value<int> id,
      Value<String> displayName,
      Value<String> normalizedKey,
      Value<int?> categoryId,
      Value<String?> upiId,
      Value<String?> notes,
      Value<int> txnCount,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> uid,
    });

final class $$MerchantsTableReferences extends BaseReferences<_$AppDatabase, $MerchantsTable, Merchant> {
  $$MerchantsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('merchants__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<int>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager($_db, $_db.categories).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$MerchantAliasesTable, List<MerchantAlias>> _merchantAliasesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.merchantAliases, aliasName: 'merchants__id__merchant_aliases__merchant_id');

  $$MerchantAliasesTableProcessedTableManager get merchantAliasesRefs {
    final manager = $$MerchantAliasesTableTableManager(
      $_db,
      $_db.merchantAliases,
    ).filter((f) => f.merchantId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_merchantAliasesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TransactionsTable, List<TxnRow>> _transactionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.transactions, aliasName: 'merchants__id__transactions__merchant_id');

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.merchantId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$MerchantsTableFilterComposer extends Composer<_$AppDatabase, $MerchantsTable> {
  $$MerchantsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get normalizedKey =>
      $composableBuilder(column: $table.normalizedKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get txnCount =>
      $composableBuilder(column: $table.txnCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> merchantAliasesRefs(Expression<bool> Function($$MerchantAliasesTableFilterComposer f) f) {
    final $$MerchantAliasesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchantAliases,
      getReferencedColumn: (t) => t.merchantId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantAliasesTableFilterComposer(
            $db: $db,
            $table: $db.merchantAliases,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(Expression<bool> Function($$TransactionsTableFilterComposer f) f) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.merchantId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MerchantsTableOrderingComposer extends Composer<_$AppDatabase, $MerchantsTable> {
  $$MerchantsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get normalizedKey =>
      $composableBuilder(column: $table.normalizedKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get txnCount =>
      $composableBuilder(column: $table.txnCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantsTableAnnotationComposer extends Composer<_$AppDatabase, $MerchantsTable> {
  $$MerchantsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => column);

  GeneratedColumn<String> get normalizedKey =>
      $composableBuilder(column: $table.normalizedKey, builder: (column) => column);

  GeneratedColumn<String> get upiId => $composableBuilder(column: $table.upiId, builder: (column) => column);

  GeneratedColumn<String> get notes => $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get txnCount => $composableBuilder(column: $table.txnCount, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> merchantAliasesRefs<T extends Object>(
    Expression<T> Function($$MerchantAliasesTableAnnotationComposer a) f,
  ) {
    final $$MerchantAliasesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchantAliases,
      getReferencedColumn: (t) => t.merchantId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantAliasesTableAnnotationComposer(
            $db: $db,
            $table: $db.merchantAliases,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(Expression<T> Function($$TransactionsTableAnnotationComposer a) f) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.merchantId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MerchantsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MerchantsTable,
          Merchant,
          $$MerchantsTableFilterComposer,
          $$MerchantsTableOrderingComposer,
          $$MerchantsTableAnnotationComposer,
          $$MerchantsTableCreateCompanionBuilder,
          $$MerchantsTableUpdateCompanionBuilder,
          (Merchant, $$MerchantsTableReferences),
          Merchant,
          PrefetchHooks Function({bool categoryId, bool merchantAliasesRefs, bool transactionsRefs})
        > {
  $$MerchantsTableTableManager(_$AppDatabase db, $MerchantsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MerchantsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MerchantsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$MerchantsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> normalizedKey = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<String?> upiId = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int> txnCount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => MerchantsCompanion(
                id: id,
                displayName: displayName,
                normalizedKey: normalizedKey,
                categoryId: categoryId,
                upiId: upiId,
                notes: notes,
                txnCount: txnCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String displayName,
                required String normalizedKey,
                Value<int?> categoryId = const Value.absent(),
                Value<String?> upiId = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int> txnCount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => MerchantsCompanion.insert(
                id: id,
                displayName: displayName,
                normalizedKey: normalizedKey,
                categoryId: categoryId,
                upiId: upiId,
                notes: notes,
                txnCount: txnCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$MerchantsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({categoryId = false, merchantAliasesRefs = false, transactionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (merchantAliasesRefs) db.merchantAliases,
                if (transactionsRefs) db.transactions,
              ],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.categoryId,
                                referencedTable: $$MerchantsTableReferences._categoryIdTable(db),
                                referencedColumn: $$MerchantsTableReferences._categoryIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (merchantAliasesRefs)
                    await $_getPrefetchedData<Merchant, $MerchantsTable, MerchantAlias>(
                      currentTable: table,
                      referencedTable: $$MerchantsTableReferences._merchantAliasesRefsTable(db),
                      managerFromTypedResult: (p0) => $$MerchantsTableReferences(db, table, p0).merchantAliasesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.merchantId == item.id),
                      typedResults: items,
                    ),
                  if (transactionsRefs)
                    await $_getPrefetchedData<Merchant, $MerchantsTable, TxnRow>(
                      currentTable: table,
                      referencedTable: $$MerchantsTableReferences._transactionsRefsTable(db),
                      managerFromTypedResult: (p0) => $$MerchantsTableReferences(db, table, p0).transactionsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.merchantId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$MerchantsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MerchantsTable,
      Merchant,
      $$MerchantsTableFilterComposer,
      $$MerchantsTableOrderingComposer,
      $$MerchantsTableAnnotationComposer,
      $$MerchantsTableCreateCompanionBuilder,
      $$MerchantsTableUpdateCompanionBuilder,
      (Merchant, $$MerchantsTableReferences),
      Merchant,
      PrefetchHooks Function({bool categoryId, bool merchantAliasesRefs, bool transactionsRefs})
    >;
typedef $$MerchantAliasesTableCreateCompanionBuilder =
    MerchantAliasesCompanion Function({
      Value<int> id,
      required int merchantId,
      required String alias,
      Value<String> source,
      Value<String?> uid,
    });
typedef $$MerchantAliasesTableUpdateCompanionBuilder =
    MerchantAliasesCompanion Function({
      Value<int> id,
      Value<int> merchantId,
      Value<String> alias,
      Value<String> source,
      Value<String?> uid,
    });

final class $$MerchantAliasesTableReferences
    extends BaseReferences<_$AppDatabase, $MerchantAliasesTable, MerchantAlias> {
  $$MerchantAliasesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MerchantsTable _merchantIdTable(_$AppDatabase db) =>
      db.merchants.createAlias('merchant_aliases__merchant_id__merchants__id');

  $$MerchantsTableProcessedTableManager get merchantId {
    final $_column = $_itemColumn<int>('merchant_id')!;

    final manager = $$MerchantsTableTableManager($_db, $_db.merchants).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_merchantIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$MerchantAliasesTableFilterComposer extends Composer<_$AppDatabase, $MerchantAliasesTable> {
  $$MerchantAliasesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$MerchantsTableFilterComposer get merchantId {
    final $$MerchantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.merchantId,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantsTableFilterComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantAliasesTableOrderingComposer extends Composer<_$AppDatabase, $MerchantAliasesTable> {
  $$MerchantAliasesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$MerchantsTableOrderingComposer get merchantId {
    final $$MerchantsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.merchantId,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantsTableOrderingComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantAliasesTableAnnotationComposer extends Composer<_$AppDatabase, $MerchantAliasesTable> {
  $$MerchantAliasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get alias => $composableBuilder(column: $table.alias, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$MerchantsTableAnnotationComposer get merchantId {
    final $$MerchantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.merchantId,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantsTableAnnotationComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantAliasesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MerchantAliasesTable,
          MerchantAlias,
          $$MerchantAliasesTableFilterComposer,
          $$MerchantAliasesTableOrderingComposer,
          $$MerchantAliasesTableAnnotationComposer,
          $$MerchantAliasesTableCreateCompanionBuilder,
          $$MerchantAliasesTableUpdateCompanionBuilder,
          (MerchantAlias, $$MerchantAliasesTableReferences),
          MerchantAlias,
          PrefetchHooks Function({bool merchantId})
        > {
  $$MerchantAliasesTableTableManager(_$AppDatabase db, $MerchantAliasesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MerchantAliasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MerchantAliasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$MerchantAliasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> merchantId = const Value.absent(),
                Value<String> alias = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => MerchantAliasesCompanion(id: id, merchantId: merchantId, alias: alias, source: source, uid: uid),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int merchantId,
                required String alias,
                Value<String> source = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => MerchantAliasesCompanion.insert(
                id: id,
                merchantId: merchantId,
                alias: alias,
                source: source,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$MerchantAliasesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({merchantId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (merchantId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.merchantId,
                                referencedTable: $$MerchantAliasesTableReferences._merchantIdTable(db),
                                referencedColumn: $$MerchantAliasesTableReferences._merchantIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MerchantAliasesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MerchantAliasesTable,
      MerchantAlias,
      $$MerchantAliasesTableFilterComposer,
      $$MerchantAliasesTableOrderingComposer,
      $$MerchantAliasesTableAnnotationComposer,
      $$MerchantAliasesTableCreateCompanionBuilder,
      $$MerchantAliasesTableUpdateCompanionBuilder,
      (MerchantAlias, $$MerchantAliasesTableReferences),
      MerchantAlias,
      PrefetchHooks Function({bool merchantId})
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      Value<int?> accountId,
      required int amountPaise,
      required String direction,
      Value<String> channel,
      Value<String> status,
      required String source,
      required DateTime occurredAt,
      Value<int?> merchantId,
      Value<String?> merchantRaw,
      Value<int?> categoryId,
      Value<String?> upiId,
      Value<String?> reference,
      Value<String?> accountSuffix,
      Value<String?> counterpartySuffix,
      Value<String?> bankName,
      Value<String?> note,
      Value<int> confidence,
      Value<bool> needsReview,
      Value<String?> reviewReason,
      Value<bool> isVerified,
      Value<bool> isTransfer,
      Value<String?> transferGroupId,
      Value<bool> isRefund,
      Value<int?> refundOfId,
      Value<int?> possibleDuplicateOfId,
      Value<bool> hasSmsSource,
      Value<bool> hasNotificationSource,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> peerTag,
      Value<int> peerSharePaise,
      Value<String?> reimburseTag,
      Value<int> reimbursePaise,
      Value<int?> reimbursedById,
      Value<String?> uid,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      Value<int?> accountId,
      Value<int> amountPaise,
      Value<String> direction,
      Value<String> channel,
      Value<String> status,
      Value<String> source,
      Value<DateTime> occurredAt,
      Value<int?> merchantId,
      Value<String?> merchantRaw,
      Value<int?> categoryId,
      Value<String?> upiId,
      Value<String?> reference,
      Value<String?> accountSuffix,
      Value<String?> counterpartySuffix,
      Value<String?> bankName,
      Value<String?> note,
      Value<int> confidence,
      Value<bool> needsReview,
      Value<String?> reviewReason,
      Value<bool> isVerified,
      Value<bool> isTransfer,
      Value<String?> transferGroupId,
      Value<bool> isRefund,
      Value<int?> refundOfId,
      Value<int?> possibleDuplicateOfId,
      Value<bool> hasSmsSource,
      Value<bool> hasNotificationSource,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> peerTag,
      Value<int> peerSharePaise,
      Value<String?> reimburseTag,
      Value<int> reimbursePaise,
      Value<int?> reimbursedById,
      Value<String?> uid,
    });

final class $$TransactionsTableReferences extends BaseReferences<_$AppDatabase, $TransactionsTable, TxnRow> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BankAccountsTable _accountIdTable(_$AppDatabase db) =>
      db.bankAccounts.createAlias('transactions__account_id__bank_accounts__id');

  $$BankAccountsTableProcessedTableManager? get accountId {
    final $_column = $_itemColumn<int>('account_id');
    if ($_column == null) return null;
    final manager = $$BankAccountsTableTableManager($_db, $_db.bankAccounts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $MerchantsTable _merchantIdTable(_$AppDatabase db) =>
      db.merchants.createAlias('transactions__merchant_id__merchants__id');

  $$MerchantsTableProcessedTableManager? get merchantId {
    final $_column = $_itemColumn<int>('merchant_id');
    if ($_column == null) return null;
    final manager = $$MerchantsTableTableManager($_db, $_db.merchants).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_merchantIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('transactions__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<int>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager($_db, $_db.categories).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$TransactionSplitsTable, List<TxnSplit>> _transactionSplitsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionSplits,
        aliasName: 'transactions__id__transaction_splits__transaction_id',
      );

  $$TransactionSplitsTableProcessedTableManager get transactionSplitsRefs {
    final manager = $$TransactionSplitsTableTableManager(
      $_db,
      $_db.transactionSplits,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionSplitsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$KhataEntriesTable, List<KhataEntry>> _khataEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.khataEntries,
        aliasName: 'transactions__id__khata_entries__linked_transaction_id',
      );

  $$KhataEntriesTableProcessedTableManager get khataEntriesRefs {
    final manager = $$KhataEntriesTableTableManager(
      $_db,
      $_db.khataEntries,
    ).filter((f) => f.linkedTransactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_khataEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$NotificationEventsTable, List<NotificationEvent>> _notificationEventsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.notificationEvents,
    aliasName: 'transactions__id__notification_events__transaction_id',
  );

  $$NotificationEventsTableProcessedTableManager get notificationEventsRefs {
    final manager = $$NotificationEventsTableTableManager(
      $_db,
      $_db.notificationEvents,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_notificationEventsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TransactionsTableFilterComposer extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get merchantRaw =>
      $composableBuilder(column: $table.merchantRaw, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountSuffix =>
      $composableBuilder(column: $table.accountSuffix, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get counterpartySuffix =>
      $composableBuilder(column: $table.counterpartySuffix, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bankName =>
      $composableBuilder(column: $table.bankName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get needsReview =>
      $composableBuilder(column: $table.needsReview, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reviewReason =>
      $composableBuilder(column: $table.reviewReason, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isVerified =>
      $composableBuilder(column: $table.isVerified, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isTransfer =>
      $composableBuilder(column: $table.isTransfer, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get transferGroupId =>
      $composableBuilder(column: $table.transferGroupId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isRefund =>
      $composableBuilder(column: $table.isRefund, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get refundOfId =>
      $composableBuilder(column: $table.refundOfId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get possibleDuplicateOfId =>
      $composableBuilder(column: $table.possibleDuplicateOfId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get hasSmsSource =>
      $composableBuilder(column: $table.hasSmsSource, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get hasNotificationSource =>
      $composableBuilder(column: $table.hasNotificationSource, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get peerTag =>
      $composableBuilder(column: $table.peerTag, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get peerSharePaise =>
      $composableBuilder(column: $table.peerSharePaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reimburseTag =>
      $composableBuilder(column: $table.reimburseTag, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reimbursePaise =>
      $composableBuilder(column: $table.reimbursePaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reimbursedById =>
      $composableBuilder(column: $table.reimbursedById, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$BankAccountsTableFilterComposer get accountId {
    final $$BankAccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.bankAccounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BankAccountsTableFilterComposer(
            $db: $db,
            $table: $db.bankAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MerchantsTableFilterComposer get merchantId {
    final $$MerchantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.merchantId,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantsTableFilterComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionSplitsRefs(Expression<bool> Function($$TransactionSplitsTableFilterComposer f) f) {
    final $$TransactionSplitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSplits,
      getReferencedColumn: (t) => t.transactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionSplitsTableFilterComposer(
            $db: $db,
            $table: $db.transactionSplits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> khataEntriesRefs(Expression<bool> Function($$KhataEntriesTableFilterComposer f) f) {
    final $$KhataEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.linkedTransactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableFilterComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> notificationEventsRefs(Expression<bool> Function($$NotificationEventsTableFilterComposer f) f) {
    final $$NotificationEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.notificationEvents,
      getReferencedColumn: (t) => t.transactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$NotificationEventsTableFilterComposer(
            $db: $db,
            $table: $db.notificationEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TransactionsTableOrderingComposer extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get merchantRaw =>
      $composableBuilder(column: $table.merchantRaw, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountSuffix =>
      $composableBuilder(column: $table.accountSuffix, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get counterpartySuffix =>
      $composableBuilder(column: $table.counterpartySuffix, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bankName =>
      $composableBuilder(column: $table.bankName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get needsReview =>
      $composableBuilder(column: $table.needsReview, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reviewReason =>
      $composableBuilder(column: $table.reviewReason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isVerified =>
      $composableBuilder(column: $table.isVerified, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isTransfer =>
      $composableBuilder(column: $table.isTransfer, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get transferGroupId =>
      $composableBuilder(column: $table.transferGroupId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isRefund =>
      $composableBuilder(column: $table.isRefund, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get refundOfId =>
      $composableBuilder(column: $table.refundOfId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get possibleDuplicateOfId =>
      $composableBuilder(column: $table.possibleDuplicateOfId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get hasSmsSource =>
      $composableBuilder(column: $table.hasSmsSource, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get hasNotificationSource =>
      $composableBuilder(column: $table.hasNotificationSource, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get peerTag =>
      $composableBuilder(column: $table.peerTag, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get peerSharePaise =>
      $composableBuilder(column: $table.peerSharePaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reimburseTag =>
      $composableBuilder(column: $table.reimburseTag, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reimbursePaise =>
      $composableBuilder(column: $table.reimbursePaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reimbursedById =>
      $composableBuilder(column: $table.reimbursedById, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$BankAccountsTableOrderingComposer get accountId {
    final $$BankAccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.bankAccounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BankAccountsTableOrderingComposer(
            $db: $db,
            $table: $db.bankAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MerchantsTableOrderingComposer get merchantId {
    final $$MerchantsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.merchantId,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantsTableOrderingComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(column: $table.amountPaise, builder: (column) => column);

  GeneratedColumn<String> get direction => $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<String> get channel => $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<String> get status => $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<String> get merchantRaw =>
      $composableBuilder(column: $table.merchantRaw, builder: (column) => column);

  GeneratedColumn<String> get upiId => $composableBuilder(column: $table.upiId, builder: (column) => column);

  GeneratedColumn<String> get reference => $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get accountSuffix =>
      $composableBuilder(column: $table.accountSuffix, builder: (column) => column);

  GeneratedColumn<String> get counterpartySuffix =>
      $composableBuilder(column: $table.counterpartySuffix, builder: (column) => column);

  GeneratedColumn<String> get bankName => $composableBuilder(column: $table.bankName, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get confidence => $composableBuilder(column: $table.confidence, builder: (column) => column);

  GeneratedColumn<bool> get needsReview => $composableBuilder(column: $table.needsReview, builder: (column) => column);

  GeneratedColumn<String> get reviewReason =>
      $composableBuilder(column: $table.reviewReason, builder: (column) => column);

  GeneratedColumn<bool> get isVerified => $composableBuilder(column: $table.isVerified, builder: (column) => column);

  GeneratedColumn<bool> get isTransfer => $composableBuilder(column: $table.isTransfer, builder: (column) => column);

  GeneratedColumn<String> get transferGroupId =>
      $composableBuilder(column: $table.transferGroupId, builder: (column) => column);

  GeneratedColumn<bool> get isRefund => $composableBuilder(column: $table.isRefund, builder: (column) => column);

  GeneratedColumn<int> get refundOfId => $composableBuilder(column: $table.refundOfId, builder: (column) => column);

  GeneratedColumn<int> get possibleDuplicateOfId =>
      $composableBuilder(column: $table.possibleDuplicateOfId, builder: (column) => column);

  GeneratedColumn<bool> get hasSmsSource =>
      $composableBuilder(column: $table.hasSmsSource, builder: (column) => column);

  GeneratedColumn<bool> get hasNotificationSource =>
      $composableBuilder(column: $table.hasNotificationSource, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get peerTag => $composableBuilder(column: $table.peerTag, builder: (column) => column);

  GeneratedColumn<int> get peerSharePaise =>
      $composableBuilder(column: $table.peerSharePaise, builder: (column) => column);

  GeneratedColumn<String> get reimburseTag =>
      $composableBuilder(column: $table.reimburseTag, builder: (column) => column);

  GeneratedColumn<int> get reimbursePaise =>
      $composableBuilder(column: $table.reimbursePaise, builder: (column) => column);

  GeneratedColumn<int> get reimbursedById =>
      $composableBuilder(column: $table.reimbursedById, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$BankAccountsTableAnnotationComposer get accountId {
    final $$BankAccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.bankAccounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BankAccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.bankAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MerchantsTableAnnotationComposer get merchantId {
    final $$MerchantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.merchantId,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MerchantsTableAnnotationComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionSplitsRefs<T extends Object>(
    Expression<T> Function($$TransactionSplitsTableAnnotationComposer a) f,
  ) {
    final $$TransactionSplitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSplits,
      getReferencedColumn: (t) => t.transactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionSplitsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactionSplits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> khataEntriesRefs<T extends Object>(Expression<T> Function($$KhataEntriesTableAnnotationComposer a) f) {
    final $$KhataEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.linkedTransactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> notificationEventsRefs<T extends Object>(
    Expression<T> Function($$NotificationEventsTableAnnotationComposer a) f,
  ) {
    final $$NotificationEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.notificationEvents,
      getReferencedColumn: (t) => t.transactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$NotificationEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.notificationEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          TxnRow,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (TxnRow, $$TransactionsTableReferences),
          TxnRow,
          PrefetchHooks Function({
            bool accountId,
            bool merchantId,
            bool categoryId,
            bool transactionSplitsRefs,
            bool khataEntriesRefs,
            bool notificationEventsRefs,
          })
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> accountId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<String> channel = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<int?> merchantId = const Value.absent(),
                Value<String?> merchantRaw = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<String?> upiId = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> accountSuffix = const Value.absent(),
                Value<String?> counterpartySuffix = const Value.absent(),
                Value<String?> bankName = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> confidence = const Value.absent(),
                Value<bool> needsReview = const Value.absent(),
                Value<String?> reviewReason = const Value.absent(),
                Value<bool> isVerified = const Value.absent(),
                Value<bool> isTransfer = const Value.absent(),
                Value<String?> transferGroupId = const Value.absent(),
                Value<bool> isRefund = const Value.absent(),
                Value<int?> refundOfId = const Value.absent(),
                Value<int?> possibleDuplicateOfId = const Value.absent(),
                Value<bool> hasSmsSource = const Value.absent(),
                Value<bool> hasNotificationSource = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> peerTag = const Value.absent(),
                Value<int> peerSharePaise = const Value.absent(),
                Value<String?> reimburseTag = const Value.absent(),
                Value<int> reimbursePaise = const Value.absent(),
                Value<int?> reimbursedById = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                accountId: accountId,
                amountPaise: amountPaise,
                direction: direction,
                channel: channel,
                status: status,
                source: source,
                occurredAt: occurredAt,
                merchantId: merchantId,
                merchantRaw: merchantRaw,
                categoryId: categoryId,
                upiId: upiId,
                reference: reference,
                accountSuffix: accountSuffix,
                counterpartySuffix: counterpartySuffix,
                bankName: bankName,
                note: note,
                confidence: confidence,
                needsReview: needsReview,
                reviewReason: reviewReason,
                isVerified: isVerified,
                isTransfer: isTransfer,
                transferGroupId: transferGroupId,
                isRefund: isRefund,
                refundOfId: refundOfId,
                possibleDuplicateOfId: possibleDuplicateOfId,
                hasSmsSource: hasSmsSource,
                hasNotificationSource: hasNotificationSource,
                createdAt: createdAt,
                updatedAt: updatedAt,
                peerTag: peerTag,
                peerSharePaise: peerSharePaise,
                reimburseTag: reimburseTag,
                reimbursePaise: reimbursePaise,
                reimbursedById: reimbursedById,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> accountId = const Value.absent(),
                required int amountPaise,
                required String direction,
                Value<String> channel = const Value.absent(),
                Value<String> status = const Value.absent(),
                required String source,
                required DateTime occurredAt,
                Value<int?> merchantId = const Value.absent(),
                Value<String?> merchantRaw = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<String?> upiId = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> accountSuffix = const Value.absent(),
                Value<String?> counterpartySuffix = const Value.absent(),
                Value<String?> bankName = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> confidence = const Value.absent(),
                Value<bool> needsReview = const Value.absent(),
                Value<String?> reviewReason = const Value.absent(),
                Value<bool> isVerified = const Value.absent(),
                Value<bool> isTransfer = const Value.absent(),
                Value<String?> transferGroupId = const Value.absent(),
                Value<bool> isRefund = const Value.absent(),
                Value<int?> refundOfId = const Value.absent(),
                Value<int?> possibleDuplicateOfId = const Value.absent(),
                Value<bool> hasSmsSource = const Value.absent(),
                Value<bool> hasNotificationSource = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> peerTag = const Value.absent(),
                Value<int> peerSharePaise = const Value.absent(),
                Value<String?> reimburseTag = const Value.absent(),
                Value<int> reimbursePaise = const Value.absent(),
                Value<int?> reimbursedById = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                amountPaise: amountPaise,
                direction: direction,
                channel: channel,
                status: status,
                source: source,
                occurredAt: occurredAt,
                merchantId: merchantId,
                merchantRaw: merchantRaw,
                categoryId: categoryId,
                upiId: upiId,
                reference: reference,
                accountSuffix: accountSuffix,
                counterpartySuffix: counterpartySuffix,
                bankName: bankName,
                note: note,
                confidence: confidence,
                needsReview: needsReview,
                reviewReason: reviewReason,
                isVerified: isVerified,
                isTransfer: isTransfer,
                transferGroupId: transferGroupId,
                isRefund: isRefund,
                refundOfId: refundOfId,
                possibleDuplicateOfId: possibleDuplicateOfId,
                hasSmsSource: hasSmsSource,
                hasNotificationSource: hasNotificationSource,
                createdAt: createdAt,
                updatedAt: updatedAt,
                peerTag: peerTag,
                peerSharePaise: peerSharePaise,
                reimburseTag: reimburseTag,
                reimbursePaise: reimbursePaise,
                reimbursedById: reimbursedById,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$TransactionsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback:
              ({
                accountId = false,
                merchantId = false,
                categoryId = false,
                transactionSplitsRefs = false,
                khataEntriesRefs = false,
                notificationEventsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionSplitsRefs) db.transactionSplits,
                    if (khataEntriesRefs) db.khataEntries,
                    if (notificationEventsRefs) db.notificationEvents,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.accountId,
                                    referencedTable: $$TransactionsTableReferences._accountIdTable(db),
                                    referencedColumn: $$TransactionsTableReferences._accountIdTable(db).id,
                                  )
                                  as T;
                        }
                        if (merchantId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.merchantId,
                                    referencedTable: $$TransactionsTableReferences._merchantIdTable(db),
                                    referencedColumn: $$TransactionsTableReferences._merchantIdTable(db).id,
                                  )
                                  as T;
                        }
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable: $$TransactionsTableReferences._categoryIdTable(db),
                                    referencedColumn: $$TransactionsTableReferences._categoryIdTable(db).id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionSplitsRefs)
                        await $_getPrefetchedData<TxnRow, $TransactionsTable, TxnSplit>(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences._transactionSplitsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(db, table, p0).transactionSplitsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.transactionId == item.id),
                          typedResults: items,
                        ),
                      if (khataEntriesRefs)
                        await $_getPrefetchedData<TxnRow, $TransactionsTable, KhataEntry>(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences._khataEntriesRefsTable(db),
                          managerFromTypedResult: (p0) => $$TransactionsTableReferences(db, table, p0).khataEntriesRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.linkedTransactionId == item.id),
                          typedResults: items,
                        ),
                      if (notificationEventsRefs)
                        await $_getPrefetchedData<TxnRow, $TransactionsTable, NotificationEvent>(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences._notificationEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(db, table, p0).notificationEventsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.transactionId == item.id),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      TxnRow,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (TxnRow, $$TransactionsTableReferences),
      TxnRow,
      PrefetchHooks Function({
        bool accountId,
        bool merchantId,
        bool categoryId,
        bool transactionSplitsRefs,
        bool khataEntriesRefs,
        bool notificationEventsRefs,
      })
    >;
typedef $$TransactionSplitsTableCreateCompanionBuilder =
    TransactionSplitsCompanion Function({
      Value<int> id,
      required int transactionId,
      Value<int?> categoryId,
      required int amountPaise,
      Value<String?> note,
      Value<String?> uid,
    });
typedef $$TransactionSplitsTableUpdateCompanionBuilder =
    TransactionSplitsCompanion Function({
      Value<int> id,
      Value<int> transactionId,
      Value<int?> categoryId,
      Value<int> amountPaise,
      Value<String?> note,
      Value<String?> uid,
    });

final class $$TransactionSplitsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionSplitsTable, TxnSplit> {
  $$TransactionSplitsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) =>
      db.transactions.createAlias('transaction_splits__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<int>('transaction_id')!;

    final manager = $$TransactionsTableTableManager($_db, $_db.transactions).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('transaction_splits__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<int>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager($_db, $_db.categories).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TransactionSplitsTableFilterComposer extends Composer<_$AppDatabase, $TransactionSplitsTable> {
  $$TransactionSplitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSplitsTableOrderingComposer extends Composer<_$AppDatabase, $TransactionSplitsTable> {
  $$TransactionSplitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSplitsTableAnnotationComposer extends Composer<_$AppDatabase, $TransactionSplitsTable> {
  $$TransactionSplitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(column: $table.amountPaise, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSplitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionSplitsTable,
          TxnSplit,
          $$TransactionSplitsTableFilterComposer,
          $$TransactionSplitsTableOrderingComposer,
          $$TransactionSplitsTableAnnotationComposer,
          $$TransactionSplitsTableCreateCompanionBuilder,
          $$TransactionSplitsTableUpdateCompanionBuilder,
          (TxnSplit, $$TransactionSplitsTableReferences),
          TxnSplit,
          PrefetchHooks Function({bool transactionId, bool categoryId})
        > {
  $$TransactionSplitsTableTableManager(_$AppDatabase db, $TransactionSplitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TransactionSplitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TransactionSplitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TransactionSplitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> transactionId = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => TransactionSplitsCompanion(
                id: id,
                transactionId: transactionId,
                categoryId: categoryId,
                amountPaise: amountPaise,
                note: note,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int transactionId,
                Value<int?> categoryId = const Value.absent(),
                required int amountPaise,
                Value<String?> note = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => TransactionSplitsCompanion.insert(
                id: id,
                transactionId: transactionId,
                categoryId: categoryId,
                amountPaise: amountPaise,
                note: note,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$TransactionSplitsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({transactionId = false, categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (transactionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionId,
                                referencedTable: $$TransactionSplitsTableReferences._transactionIdTable(db),
                                referencedColumn: $$TransactionSplitsTableReferences._transactionIdTable(db).id,
                              )
                              as T;
                    }
                    if (categoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.categoryId,
                                referencedTable: $$TransactionSplitsTableReferences._categoryIdTable(db),
                                referencedColumn: $$TransactionSplitsTableReferences._categoryIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TransactionSplitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionSplitsTable,
      TxnSplit,
      $$TransactionSplitsTableFilterComposer,
      $$TransactionSplitsTableOrderingComposer,
      $$TransactionSplitsTableAnnotationComposer,
      $$TransactionSplitsTableCreateCompanionBuilder,
      $$TransactionSplitsTableUpdateCompanionBuilder,
      (TxnSplit, $$TransactionSplitsTableReferences),
      TxnSplit,
      PrefetchHooks Function({bool transactionId, bool categoryId})
    >;
typedef $$KhataContactsTableCreateCompanionBuilder =
    KhataContactsCompanion Function({
      Value<int> id,
      required String name,
      Value<String?> phone,
      Value<String?> note,
      Value<bool> isArchived,
      Value<DateTime> createdAt,
      Value<String?> uid,
    });
typedef $$KhataContactsTableUpdateCompanionBuilder =
    KhataContactsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String?> phone,
      Value<String?> note,
      Value<bool> isArchived,
      Value<DateTime> createdAt,
      Value<String?> uid,
    });

final class $$KhataContactsTableReferences extends BaseReferences<_$AppDatabase, $KhataContactsTable, KhataContact> {
  $$KhataContactsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$KhataEntriesTable, List<KhataEntry>> _khataEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.khataEntries, aliasName: 'khata_contacts__id__khata_entries__contact_id');

  $$KhataEntriesTableProcessedTableManager get khataEntriesRefs {
    final manager = $$KhataEntriesTableTableManager(
      $_db,
      $_db.khataEntries,
    ).filter((f) => f.contactId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_khataEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$KhataAdjustmentsTable, List<KhataAdjustment>> _khataAdjustmentsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.khataAdjustments,
    aliasName: 'khata_contacts__id__khata_adjustments__contact_id',
  );

  $$KhataAdjustmentsTableProcessedTableManager get khataAdjustmentsRefs {
    final manager = $$KhataAdjustmentsTableTableManager(
      $_db,
      $_db.khataAdjustments,
    ).filter((f) => f.contactId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_khataAdjustmentsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SettlementsTable, List<Settlement>> _settlementsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.settlements, aliasName: 'khata_contacts__id__settlements__contact_id');

  $$SettlementsTableProcessedTableManager get settlementsRefs {
    final manager = $$SettlementsTableTableManager(
      $_db,
      $_db.settlements,
    ).filter((f) => f.contactId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_settlementsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$KhataContactsTableFilterComposer extends Composer<_$AppDatabase, $KhataContactsTable> {
  $$KhataContactsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived =>
      $composableBuilder(column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  Expression<bool> khataEntriesRefs(Expression<bool> Function($$KhataEntriesTableFilterComposer f) f) {
    final $$KhataEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.contactId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableFilterComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> khataAdjustmentsRefs(Expression<bool> Function($$KhataAdjustmentsTableFilterComposer f) f) {
    final $$KhataAdjustmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.khataAdjustments,
      getReferencedColumn: (t) => t.contactId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataAdjustmentsTableFilterComposer(
            $db: $db,
            $table: $db.khataAdjustments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> settlementsRefs(Expression<bool> Function($$SettlementsTableFilterComposer f) f) {
    final $$SettlementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.contactId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SettlementsTableFilterComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KhataContactsTableOrderingComposer extends Composer<_$AppDatabase, $KhataContactsTable> {
  $$KhataContactsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived =>
      $composableBuilder(column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));
}

class $$KhataContactsTableAnnotationComposer extends Composer<_$AppDatabase, $KhataContactsTable> {
  $$KhataContactsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone => $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  Expression<T> khataEntriesRefs<T extends Object>(Expression<T> Function($$KhataEntriesTableAnnotationComposer a) f) {
    final $$KhataEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.contactId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> khataAdjustmentsRefs<T extends Object>(
    Expression<T> Function($$KhataAdjustmentsTableAnnotationComposer a) f,
  ) {
    final $$KhataAdjustmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.khataAdjustments,
      getReferencedColumn: (t) => t.contactId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataAdjustmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.khataAdjustments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> settlementsRefs<T extends Object>(Expression<T> Function($$SettlementsTableAnnotationComposer a) f) {
    final $$SettlementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.contactId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SettlementsTableAnnotationComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KhataContactsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KhataContactsTable,
          KhataContact,
          $$KhataContactsTableFilterComposer,
          $$KhataContactsTableOrderingComposer,
          $$KhataContactsTableAnnotationComposer,
          $$KhataContactsTableCreateCompanionBuilder,
          $$KhataContactsTableUpdateCompanionBuilder,
          (KhataContact, $$KhataContactsTableReferences),
          KhataContact,
          PrefetchHooks Function({bool khataEntriesRefs, bool khataAdjustmentsRefs, bool settlementsRefs})
        > {
  $$KhataContactsTableTableManager(_$AppDatabase db, $KhataContactsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$KhataContactsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$KhataContactsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$KhataContactsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => KhataContactsCompanion(
                id: id,
                name: name,
                phone: phone,
                note: note,
                isArchived: isArchived,
                createdAt: createdAt,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> phone = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => KhataContactsCompanion.insert(
                id: id,
                name: name,
                phone: phone,
                note: note,
                isArchived: isArchived,
                createdAt: createdAt,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$KhataContactsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({khataEntriesRefs = false, khataAdjustmentsRefs = false, settlementsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (khataEntriesRefs) db.khataEntries,
                if (khataAdjustmentsRefs) db.khataAdjustments,
                if (settlementsRefs) db.settlements,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (khataEntriesRefs)
                    await $_getPrefetchedData<KhataContact, $KhataContactsTable, KhataEntry>(
                      currentTable: table,
                      referencedTable: $$KhataContactsTableReferences._khataEntriesRefsTable(db),
                      managerFromTypedResult: (p0) => $$KhataContactsTableReferences(db, table, p0).khataEntriesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.contactId == item.id),
                      typedResults: items,
                    ),
                  if (khataAdjustmentsRefs)
                    await $_getPrefetchedData<KhataContact, $KhataContactsTable, KhataAdjustment>(
                      currentTable: table,
                      referencedTable: $$KhataContactsTableReferences._khataAdjustmentsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$KhataContactsTableReferences(db, table, p0).khataAdjustmentsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.contactId == item.id),
                      typedResults: items,
                    ),
                  if (settlementsRefs)
                    await $_getPrefetchedData<KhataContact, $KhataContactsTable, Settlement>(
                      currentTable: table,
                      referencedTable: $$KhataContactsTableReferences._settlementsRefsTable(db),
                      managerFromTypedResult: (p0) => $$KhataContactsTableReferences(db, table, p0).settlementsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.contactId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$KhataContactsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KhataContactsTable,
      KhataContact,
      $$KhataContactsTableFilterComposer,
      $$KhataContactsTableOrderingComposer,
      $$KhataContactsTableAnnotationComposer,
      $$KhataContactsTableCreateCompanionBuilder,
      $$KhataContactsTableUpdateCompanionBuilder,
      (KhataContact, $$KhataContactsTableReferences),
      KhataContact,
      PrefetchHooks Function({bool khataEntriesRefs, bool khataAdjustmentsRefs, bool settlementsRefs})
    >;
typedef $$KhataEntriesTableCreateCompanionBuilder =
    KhataEntriesCompanion Function({
      Value<int> id,
      required int contactId,
      required String direction,
      required int amountPaise,
      required DateTime occurredAt,
      Value<DateTime?> dueDate,
      Value<String?> note,
      Value<int?> linkedTransactionId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<bool> isOpening,
      Value<String?> uid,
    });
typedef $$KhataEntriesTableUpdateCompanionBuilder =
    KhataEntriesCompanion Function({
      Value<int> id,
      Value<int> contactId,
      Value<String> direction,
      Value<int> amountPaise,
      Value<DateTime> occurredAt,
      Value<DateTime?> dueDate,
      Value<String?> note,
      Value<int?> linkedTransactionId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<bool> isOpening,
      Value<String?> uid,
    });

final class $$KhataEntriesTableReferences extends BaseReferences<_$AppDatabase, $KhataEntriesTable, KhataEntry> {
  $$KhataEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KhataContactsTable _contactIdTable(_$AppDatabase db) =>
      db.khataContacts.createAlias('khata_entries__contact_id__khata_contacts__id');

  $$KhataContactsTableProcessedTableManager get contactId {
    final $_column = $_itemColumn<int>('contact_id')!;

    final manager = $$KhataContactsTableTableManager($_db, $_db.khataContacts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_contactIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $TransactionsTable _linkedTransactionIdTable(_$AppDatabase db) =>
      db.transactions.createAlias('khata_entries__linked_transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager? get linkedTransactionId {
    final $_column = $_itemColumn<int>('linked_transaction_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager($_db, $_db.transactions).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_linkedTransactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$KhataAdjustmentsTable, List<KhataAdjustment>> _khataAdjustmentsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.khataAdjustments, aliasName: 'khata_entries__id__khata_adjustments__entry_id');

  $$KhataAdjustmentsTableProcessedTableManager get khataAdjustmentsRefs {
    final manager = $$KhataAdjustmentsTableTableManager(
      $_db,
      $_db.khataAdjustments,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_khataAdjustmentsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SettlementsTable, List<Settlement>> _settlementsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.settlements, aliasName: 'khata_entries__id__settlements__entry_id');

  $$SettlementsTableProcessedTableManager get settlementsRefs {
    final manager = $$SettlementsTableTableManager(
      $_db,
      $_db.settlements,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_settlementsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$KhataEntriesTableFilterComposer extends Composer<_$AppDatabase, $KhataEntriesTable> {
  $$KhataEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isOpening =>
      $composableBuilder(column: $table.isOpening, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$KhataContactsTableFilterComposer get contactId {
    final $$KhataContactsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.khataContacts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataContactsTableFilterComposer(
            $db: $db,
            $table: $db.khataContacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableFilterComposer get linkedTransactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkedTransactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> khataAdjustmentsRefs(Expression<bool> Function($$KhataAdjustmentsTableFilterComposer f) f) {
    final $$KhataAdjustmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.khataAdjustments,
      getReferencedColumn: (t) => t.entryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataAdjustmentsTableFilterComposer(
            $db: $db,
            $table: $db.khataAdjustments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> settlementsRefs(Expression<bool> Function($$SettlementsTableFilterComposer f) f) {
    final $$SettlementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.entryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SettlementsTableFilterComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KhataEntriesTableOrderingComposer extends Composer<_$AppDatabase, $KhataEntriesTable> {
  $$KhataEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isOpening =>
      $composableBuilder(column: $table.isOpening, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$KhataContactsTableOrderingComposer get contactId {
    final $$KhataContactsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.khataContacts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataContactsTableOrderingComposer(
            $db: $db,
            $table: $db.khataContacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableOrderingComposer get linkedTransactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkedTransactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KhataEntriesTableAnnotationComposer extends Composer<_$AppDatabase, $KhataEntriesTable> {
  $$KhataEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get direction => $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(column: $table.amountPaise, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<DateTime> get dueDate => $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isOpening => $composableBuilder(column: $table.isOpening, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$KhataContactsTableAnnotationComposer get contactId {
    final $$KhataContactsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.khataContacts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataContactsTableAnnotationComposer(
            $db: $db,
            $table: $db.khataContacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableAnnotationComposer get linkedTransactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkedTransactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> khataAdjustmentsRefs<T extends Object>(
    Expression<T> Function($$KhataAdjustmentsTableAnnotationComposer a) f,
  ) {
    final $$KhataAdjustmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.khataAdjustments,
      getReferencedColumn: (t) => t.entryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataAdjustmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.khataAdjustments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> settlementsRefs<T extends Object>(Expression<T> Function($$SettlementsTableAnnotationComposer a) f) {
    final $$SettlementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.entryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SettlementsTableAnnotationComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KhataEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KhataEntriesTable,
          KhataEntry,
          $$KhataEntriesTableFilterComposer,
          $$KhataEntriesTableOrderingComposer,
          $$KhataEntriesTableAnnotationComposer,
          $$KhataEntriesTableCreateCompanionBuilder,
          $$KhataEntriesTableUpdateCompanionBuilder,
          (KhataEntry, $$KhataEntriesTableReferences),
          KhataEntry,
          PrefetchHooks Function({
            bool contactId,
            bool linkedTransactionId,
            bool khataAdjustmentsRefs,
            bool settlementsRefs,
          })
        > {
  $$KhataEntriesTableTableManager(_$AppDatabase db, $KhataEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$KhataEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$KhataEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$KhataEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> contactId = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> linkedTransactionId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isOpening = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => KhataEntriesCompanion(
                id: id,
                contactId: contactId,
                direction: direction,
                amountPaise: amountPaise,
                occurredAt: occurredAt,
                dueDate: dueDate,
                note: note,
                linkedTransactionId: linkedTransactionId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                isOpening: isOpening,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int contactId,
                required String direction,
                required int amountPaise,
                required DateTime occurredAt,
                Value<DateTime?> dueDate = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> linkedTransactionId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isOpening = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => KhataEntriesCompanion.insert(
                id: id,
                contactId: contactId,
                direction: direction,
                amountPaise: amountPaise,
                occurredAt: occurredAt,
                dueDate: dueDate,
                note: note,
                linkedTransactionId: linkedTransactionId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                isOpening: isOpening,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$KhataEntriesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback:
              ({
                contactId = false,
                linkedTransactionId = false,
                khataAdjustmentsRefs = false,
                settlementsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (khataAdjustmentsRefs) db.khataAdjustments,
                    if (settlementsRefs) db.settlements,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (contactId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.contactId,
                                    referencedTable: $$KhataEntriesTableReferences._contactIdTable(db),
                                    referencedColumn: $$KhataEntriesTableReferences._contactIdTable(db).id,
                                  )
                                  as T;
                        }
                        if (linkedTransactionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.linkedTransactionId,
                                    referencedTable: $$KhataEntriesTableReferences._linkedTransactionIdTable(db),
                                    referencedColumn: $$KhataEntriesTableReferences._linkedTransactionIdTable(db).id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (khataAdjustmentsRefs)
                        await $_getPrefetchedData<KhataEntry, $KhataEntriesTable, KhataAdjustment>(
                          currentTable: table,
                          referencedTable: $$KhataEntriesTableReferences._khataAdjustmentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$KhataEntriesTableReferences(db, table, p0).khataAdjustmentsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.entryId == item.id),
                          typedResults: items,
                        ),
                      if (settlementsRefs)
                        await $_getPrefetchedData<KhataEntry, $KhataEntriesTable, Settlement>(
                          currentTable: table,
                          referencedTable: $$KhataEntriesTableReferences._settlementsRefsTable(db),
                          managerFromTypedResult: (p0) => $$KhataEntriesTableReferences(db, table, p0).settlementsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.entryId == item.id),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$KhataEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KhataEntriesTable,
      KhataEntry,
      $$KhataEntriesTableFilterComposer,
      $$KhataEntriesTableOrderingComposer,
      $$KhataEntriesTableAnnotationComposer,
      $$KhataEntriesTableCreateCompanionBuilder,
      $$KhataEntriesTableUpdateCompanionBuilder,
      (KhataEntry, $$KhataEntriesTableReferences),
      KhataEntry,
      PrefetchHooks Function({
        bool contactId,
        bool linkedTransactionId,
        bool khataAdjustmentsRefs,
        bool settlementsRefs,
      })
    >;
typedef $$KhataAdjustmentsTableCreateCompanionBuilder =
    KhataAdjustmentsCompanion Function({
      Value<int> id,
      required int contactId,
      Value<int?> entryId,
      required String type,
      Value<String?> label,
      required int deltaPaise,
      Value<String?> note,
      Value<bool> isActive,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> reversedAt,
      Value<String?> uid,
    });
typedef $$KhataAdjustmentsTableUpdateCompanionBuilder =
    KhataAdjustmentsCompanion Function({
      Value<int> id,
      Value<int> contactId,
      Value<int?> entryId,
      Value<String> type,
      Value<String?> label,
      Value<int> deltaPaise,
      Value<String?> note,
      Value<bool> isActive,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> reversedAt,
      Value<String?> uid,
    });

final class $$KhataAdjustmentsTableReferences
    extends BaseReferences<_$AppDatabase, $KhataAdjustmentsTable, KhataAdjustment> {
  $$KhataAdjustmentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KhataContactsTable _contactIdTable(_$AppDatabase db) =>
      db.khataContacts.createAlias('khata_adjustments__contact_id__khata_contacts__id');

  $$KhataContactsTableProcessedTableManager get contactId {
    final $_column = $_itemColumn<int>('contact_id')!;

    final manager = $$KhataContactsTableTableManager($_db, $_db.khataContacts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_contactIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $KhataEntriesTable _entryIdTable(_$AppDatabase db) =>
      db.khataEntries.createAlias('khata_adjustments__entry_id__khata_entries__id');

  $$KhataEntriesTableProcessedTableManager? get entryId {
    final $_column = $_itemColumn<int>('entry_id');
    if ($_column == null) return null;
    final manager = $$KhataEntriesTableTableManager($_db, $_db.khataEntries).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$KhataAdjustmentsTableFilterComposer extends Composer<_$AppDatabase, $KhataAdjustmentsTable> {
  $$KhataAdjustmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deltaPaise =>
      $composableBuilder(column: $table.deltaPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get reversedAt =>
      $composableBuilder(column: $table.reversedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$KhataContactsTableFilterComposer get contactId {
    final $$KhataContactsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.khataContacts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataContactsTableFilterComposer(
            $db: $db,
            $table: $db.khataContacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$KhataEntriesTableFilterComposer get entryId {
    final $$KhataEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableFilterComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KhataAdjustmentsTableOrderingComposer extends Composer<_$AppDatabase, $KhataAdjustmentsTable> {
  $$KhataAdjustmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deltaPaise =>
      $composableBuilder(column: $table.deltaPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get reversedAt =>
      $composableBuilder(column: $table.reversedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$KhataContactsTableOrderingComposer get contactId {
    final $$KhataContactsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.khataContacts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataContactsTableOrderingComposer(
            $db: $db,
            $table: $db.khataContacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$KhataEntriesTableOrderingComposer get entryId {
    final $$KhataEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KhataAdjustmentsTableAnnotationComposer extends Composer<_$AppDatabase, $KhataAdjustmentsTable> {
  $$KhataAdjustmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type => $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get label => $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get deltaPaise => $composableBuilder(column: $table.deltaPaise, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get isActive => $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get reversedAt =>
      $composableBuilder(column: $table.reversedAt, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$KhataContactsTableAnnotationComposer get contactId {
    final $$KhataContactsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.khataContacts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataContactsTableAnnotationComposer(
            $db: $db,
            $table: $db.khataContacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$KhataEntriesTableAnnotationComposer get entryId {
    final $$KhataEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KhataAdjustmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KhataAdjustmentsTable,
          KhataAdjustment,
          $$KhataAdjustmentsTableFilterComposer,
          $$KhataAdjustmentsTableOrderingComposer,
          $$KhataAdjustmentsTableAnnotationComposer,
          $$KhataAdjustmentsTableCreateCompanionBuilder,
          $$KhataAdjustmentsTableUpdateCompanionBuilder,
          (KhataAdjustment, $$KhataAdjustmentsTableReferences),
          KhataAdjustment,
          PrefetchHooks Function({bool contactId, bool entryId})
        > {
  $$KhataAdjustmentsTableTableManager(_$AppDatabase db, $KhataAdjustmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$KhataAdjustmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$KhataAdjustmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$KhataAdjustmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> contactId = const Value.absent(),
                Value<int?> entryId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<int> deltaPaise = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> reversedAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => KhataAdjustmentsCompanion(
                id: id,
                contactId: contactId,
                entryId: entryId,
                type: type,
                label: label,
                deltaPaise: deltaPaise,
                note: note,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                reversedAt: reversedAt,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int contactId,
                Value<int?> entryId = const Value.absent(),
                required String type,
                Value<String?> label = const Value.absent(),
                required int deltaPaise,
                Value<String?> note = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> reversedAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => KhataAdjustmentsCompanion.insert(
                id: id,
                contactId: contactId,
                entryId: entryId,
                type: type,
                label: label,
                deltaPaise: deltaPaise,
                note: note,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                reversedAt: reversedAt,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$KhataAdjustmentsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({contactId = false, entryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (contactId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.contactId,
                                referencedTable: $$KhataAdjustmentsTableReferences._contactIdTable(db),
                                referencedColumn: $$KhataAdjustmentsTableReferences._contactIdTable(db).id,
                              )
                              as T;
                    }
                    if (entryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.entryId,
                                referencedTable: $$KhataAdjustmentsTableReferences._entryIdTable(db),
                                referencedColumn: $$KhataAdjustmentsTableReferences._entryIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$KhataAdjustmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KhataAdjustmentsTable,
      KhataAdjustment,
      $$KhataAdjustmentsTableFilterComposer,
      $$KhataAdjustmentsTableOrderingComposer,
      $$KhataAdjustmentsTableAnnotationComposer,
      $$KhataAdjustmentsTableCreateCompanionBuilder,
      $$KhataAdjustmentsTableUpdateCompanionBuilder,
      (KhataAdjustment, $$KhataAdjustmentsTableReferences),
      KhataAdjustment,
      PrefetchHooks Function({bool contactId, bool entryId})
    >;
typedef $$SettlementsTableCreateCompanionBuilder =
    SettlementsCompanion Function({
      Value<int> id,
      required int contactId,
      Value<int?> entryId,
      required int amountPaise,
      required String direction,
      required int balanceBeforePaise,
      required int balanceAfterPaise,
      required DateTime settledAt,
      Value<String?> note,
      Value<String?> uid,
    });
typedef $$SettlementsTableUpdateCompanionBuilder =
    SettlementsCompanion Function({
      Value<int> id,
      Value<int> contactId,
      Value<int?> entryId,
      Value<int> amountPaise,
      Value<String> direction,
      Value<int> balanceBeforePaise,
      Value<int> balanceAfterPaise,
      Value<DateTime> settledAt,
      Value<String?> note,
      Value<String?> uid,
    });

final class $$SettlementsTableReferences extends BaseReferences<_$AppDatabase, $SettlementsTable, Settlement> {
  $$SettlementsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $KhataContactsTable _contactIdTable(_$AppDatabase db) =>
      db.khataContacts.createAlias('settlements__contact_id__khata_contacts__id');

  $$KhataContactsTableProcessedTableManager get contactId {
    final $_column = $_itemColumn<int>('contact_id')!;

    final manager = $$KhataContactsTableTableManager($_db, $_db.khataContacts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_contactIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $KhataEntriesTable _entryIdTable(_$AppDatabase db) =>
      db.khataEntries.createAlias('settlements__entry_id__khata_entries__id');

  $$KhataEntriesTableProcessedTableManager? get entryId {
    final $_column = $_itemColumn<int>('entry_id');
    if ($_column == null) return null;
    final manager = $$KhataEntriesTableTableManager($_db, $_db.khataEntries).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$SettlementsTableFilterComposer extends Composer<_$AppDatabase, $SettlementsTable> {
  $$SettlementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get balanceBeforePaise =>
      $composableBuilder(column: $table.balanceBeforePaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get balanceAfterPaise =>
      $composableBuilder(column: $table.balanceAfterPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get settledAt =>
      $composableBuilder(column: $table.settledAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$KhataContactsTableFilterComposer get contactId {
    final $$KhataContactsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.khataContacts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataContactsTableFilterComposer(
            $db: $db,
            $table: $db.khataContacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$KhataEntriesTableFilterComposer get entryId {
    final $$KhataEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableFilterComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettlementsTableOrderingComposer extends Composer<_$AppDatabase, $SettlementsTable> {
  $$SettlementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get balanceBeforePaise =>
      $composableBuilder(column: $table.balanceBeforePaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get balanceAfterPaise =>
      $composableBuilder(column: $table.balanceAfterPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get settledAt =>
      $composableBuilder(column: $table.settledAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$KhataContactsTableOrderingComposer get contactId {
    final $$KhataContactsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.khataContacts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataContactsTableOrderingComposer(
            $db: $db,
            $table: $db.khataContacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$KhataEntriesTableOrderingComposer get entryId {
    final $$KhataEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettlementsTableAnnotationComposer extends Composer<_$AppDatabase, $SettlementsTable> {
  $$SettlementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(column: $table.amountPaise, builder: (column) => column);

  GeneratedColumn<String> get direction => $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<int> get balanceBeforePaise =>
      $composableBuilder(column: $table.balanceBeforePaise, builder: (column) => column);

  GeneratedColumn<int> get balanceAfterPaise =>
      $composableBuilder(column: $table.balanceAfterPaise, builder: (column) => column);

  GeneratedColumn<DateTime> get settledAt => $composableBuilder(column: $table.settledAt, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$KhataContactsTableAnnotationComposer get contactId {
    final $$KhataContactsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.khataContacts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataContactsTableAnnotationComposer(
            $db: $db,
            $table: $db.khataContacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$KhataEntriesTableAnnotationComposer get entryId {
    final $$KhataEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.khataEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$KhataEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.khataEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettlementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettlementsTable,
          Settlement,
          $$SettlementsTableFilterComposer,
          $$SettlementsTableOrderingComposer,
          $$SettlementsTableAnnotationComposer,
          $$SettlementsTableCreateCompanionBuilder,
          $$SettlementsTableUpdateCompanionBuilder,
          (Settlement, $$SettlementsTableReferences),
          Settlement,
          PrefetchHooks Function({bool contactId, bool entryId})
        > {
  $$SettlementsTableTableManager(_$AppDatabase db, $SettlementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SettlementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SettlementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SettlementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> contactId = const Value.absent(),
                Value<int?> entryId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<int> balanceBeforePaise = const Value.absent(),
                Value<int> balanceAfterPaise = const Value.absent(),
                Value<DateTime> settledAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => SettlementsCompanion(
                id: id,
                contactId: contactId,
                entryId: entryId,
                amountPaise: amountPaise,
                direction: direction,
                balanceBeforePaise: balanceBeforePaise,
                balanceAfterPaise: balanceAfterPaise,
                settledAt: settledAt,
                note: note,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int contactId,
                Value<int?> entryId = const Value.absent(),
                required int amountPaise,
                required String direction,
                required int balanceBeforePaise,
                required int balanceAfterPaise,
                required DateTime settledAt,
                Value<String?> note = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => SettlementsCompanion.insert(
                id: id,
                contactId: contactId,
                entryId: entryId,
                amountPaise: amountPaise,
                direction: direction,
                balanceBeforePaise: balanceBeforePaise,
                balanceAfterPaise: balanceAfterPaise,
                settledAt: settledAt,
                note: note,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$SettlementsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({contactId = false, entryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (contactId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.contactId,
                                referencedTable: $$SettlementsTableReferences._contactIdTable(db),
                                referencedColumn: $$SettlementsTableReferences._contactIdTable(db).id,
                              )
                              as T;
                    }
                    if (entryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.entryId,
                                referencedTable: $$SettlementsTableReferences._entryIdTable(db),
                                referencedColumn: $$SettlementsTableReferences._entryIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SettlementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettlementsTable,
      Settlement,
      $$SettlementsTableFilterComposer,
      $$SettlementsTableOrderingComposer,
      $$SettlementsTableAnnotationComposer,
      $$SettlementsTableCreateCompanionBuilder,
      $$SettlementsTableUpdateCompanionBuilder,
      (Settlement, $$SettlementsTableReferences),
      Settlement,
      PrefetchHooks Function({bool contactId, bool entryId})
    >;
typedef $$AttachmentsTableCreateCompanionBuilder =
    AttachmentsCompanion Function({
      Value<int> id,
      required String ownerType,
      required int ownerId,
      required String filePath,
      Value<String> mimeType,
      Value<DateTime> createdAt,
      Value<String?> uid,
    });
typedef $$AttachmentsTableUpdateCompanionBuilder =
    AttachmentsCompanion Function({
      Value<int> id,
      Value<String> ownerType,
      Value<int> ownerId,
      Value<String> filePath,
      Value<String> mimeType,
      Value<DateTime> createdAt,
      Value<String?> uid,
    });

class $$AttachmentsTableFilterComposer extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ownerType =>
      $composableBuilder(column: $table.ownerType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));
}

class $$AttachmentsTableOrderingComposer extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ownerType =>
      $composableBuilder(column: $table.ownerType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));
}

class $$AttachmentsTableAnnotationComposer extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerType => $composableBuilder(column: $table.ownerType, builder: (column) => column);

  GeneratedColumn<int> get ownerId => $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get filePath => $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get mimeType => $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);
}

class $$AttachmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AttachmentsTable,
          Attachment,
          $$AttachmentsTableFilterComposer,
          $$AttachmentsTableOrderingComposer,
          $$AttachmentsTableAnnotationComposer,
          $$AttachmentsTableCreateCompanionBuilder,
          $$AttachmentsTableUpdateCompanionBuilder,
          (Attachment, BaseReferences<_$AppDatabase, $AttachmentsTable, Attachment>),
          Attachment,
          PrefetchHooks Function()
        > {
  $$AttachmentsTableTableManager(_$AppDatabase db, $AttachmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AttachmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AttachmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AttachmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> ownerType = const Value.absent(),
                Value<int> ownerId = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => AttachmentsCompanion(
                id: id,
                ownerType: ownerType,
                ownerId: ownerId,
                filePath: filePath,
                mimeType: mimeType,
                createdAt: createdAt,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String ownerType,
                required int ownerId,
                required String filePath,
                Value<String> mimeType = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => AttachmentsCompanion.insert(
                id: id,
                ownerType: ownerType,
                ownerId: ownerId,
                filePath: filePath,
                mimeType: mimeType,
                createdAt: createdAt,
                uid: uid,
              ),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AttachmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AttachmentsTable,
      Attachment,
      $$AttachmentsTableFilterComposer,
      $$AttachmentsTableOrderingComposer,
      $$AttachmentsTableAnnotationComposer,
      $$AttachmentsTableCreateCompanionBuilder,
      $$AttachmentsTableUpdateCompanionBuilder,
      (Attachment, BaseReferences<_$AppDatabase, $AttachmentsTable, Attachment>),
      Attachment,
      PrefetchHooks Function()
    >;
typedef $$BudgetsTableCreateCompanionBuilder =
    BudgetsCompanion Function({
      Value<int> id,
      Value<int?> categoryId,
      required int monthlyLimitPaise,
      Value<bool> isActive,
      Value<DateTime> createdAt,
      Value<String?> uid,
    });
typedef $$BudgetsTableUpdateCompanionBuilder =
    BudgetsCompanion Function({
      Value<int> id,
      Value<int?> categoryId,
      Value<int> monthlyLimitPaise,
      Value<bool> isActive,
      Value<DateTime> createdAt,
      Value<String?> uid,
    });

final class $$BudgetsTableReferences extends BaseReferences<_$AppDatabase, $BudgetsTable, Budget> {
  $$BudgetsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('budgets__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<int>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager($_db, $_db.categories).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$BudgetsTableFilterComposer extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get monthlyLimitPaise =>
      $composableBuilder(column: $table.monthlyLimitPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableOrderingComposer extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get monthlyLimitPaise =>
      $composableBuilder(column: $table.monthlyLimitPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableAnnotationComposer extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get monthlyLimitPaise =>
      $composableBuilder(column: $table.monthlyLimitPaise, builder: (column) => column);

  GeneratedColumn<bool> get isActive => $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetsTable,
          Budget,
          $$BudgetsTableFilterComposer,
          $$BudgetsTableOrderingComposer,
          $$BudgetsTableAnnotationComposer,
          $$BudgetsTableCreateCompanionBuilder,
          $$BudgetsTableUpdateCompanionBuilder,
          (Budget, $$BudgetsTableReferences),
          Budget,
          PrefetchHooks Function({bool categoryId})
        > {
  $$BudgetsTableTableManager(_$AppDatabase db, $BudgetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BudgetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BudgetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BudgetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<int> monthlyLimitPaise = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => BudgetsCompanion(
                id: id,
                categoryId: categoryId,
                monthlyLimitPaise: monthlyLimitPaise,
                isActive: isActive,
                createdAt: createdAt,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                required int monthlyLimitPaise,
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => BudgetsCompanion.insert(
                id: id,
                categoryId: categoryId,
                monthlyLimitPaise: monthlyLimitPaise,
                isActive: isActive,
                createdAt: createdAt,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$BudgetsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.categoryId,
                                referencedTable: $$BudgetsTableReferences._categoryIdTable(db),
                                referencedColumn: $$BudgetsTableReferences._categoryIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BudgetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetsTable,
      Budget,
      $$BudgetsTableFilterComposer,
      $$BudgetsTableOrderingComposer,
      $$BudgetsTableAnnotationComposer,
      $$BudgetsTableCreateCompanionBuilder,
      $$BudgetsTableUpdateCompanionBuilder,
      (Budget, $$BudgetsTableReferences),
      Budget,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({required String key, required String value, Value<int> rowid});
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({Value<String> key, Value<String> value, Value<int> rowid});

class $$AppSettingsTableFilterComposer extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$AppSettingsTableOrderingComposer extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$AppSettingsTableAnnotationComposer extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value => $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (AppSetting, BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({required String key, required String value, Value<int> rowid = const Value.absent()}) =>
                  AppSettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (AppSetting, BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $$NotificationEventsTableCreateCompanionBuilder =
    NotificationEventsCompanion Function({
      Value<int> id,
      required String source,
      required String sender,
      required DateTime receivedAt,
      required String contentHash,
      required String status,
      Value<int?> transactionId,
      Value<String?> reason,
      Value<String?> body,
    });
typedef $$NotificationEventsTableUpdateCompanionBuilder =
    NotificationEventsCompanion Function({
      Value<int> id,
      Value<String> source,
      Value<String> sender,
      Value<DateTime> receivedAt,
      Value<String> contentHash,
      Value<String> status,
      Value<int?> transactionId,
      Value<String?> reason,
      Value<String?> body,
    });

final class $$NotificationEventsTableReferences
    extends BaseReferences<_$AppDatabase, $NotificationEventsTable, NotificationEvent> {
  $$NotificationEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) =>
      db.transactions.createAlias('notification_events__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager? get transactionId {
    final $_column = $_itemColumn<int>('transaction_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager($_db, $_db.transactions).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$NotificationEventsTableFilterComposer extends Composer<_$AppDatabase, $NotificationEventsTable> {
  $$NotificationEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sender =>
      $composableBuilder(column: $table.sender, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contentHash =>
      $composableBuilder(column: $table.contentHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(column: $table.body, builder: (column) => ColumnFilters(column));

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationEventsTableOrderingComposer extends Composer<_$AppDatabase, $NotificationEventsTable> {
  $$NotificationEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sender =>
      $composableBuilder(column: $table.sender, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contentHash =>
      $composableBuilder(column: $table.contentHash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => ColumnOrderings(column));

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationEventsTableAnnotationComposer extends Composer<_$AppDatabase, $NotificationEventsTable> {
  $$NotificationEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get sender => $composableBuilder(column: $table.sender, builder: (column) => column);

  GeneratedColumn<DateTime> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => column);

  GeneratedColumn<String> get contentHash =>
      $composableBuilder(column: $table.contentHash, builder: (column) => column);

  GeneratedColumn<String> get status => $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get reason => $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get body => $composableBuilder(column: $table.body, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationEventsTable,
          NotificationEvent,
          $$NotificationEventsTableFilterComposer,
          $$NotificationEventsTableOrderingComposer,
          $$NotificationEventsTableAnnotationComposer,
          $$NotificationEventsTableCreateCompanionBuilder,
          $$NotificationEventsTableUpdateCompanionBuilder,
          (NotificationEvent, $$NotificationEventsTableReferences),
          NotificationEvent,
          PrefetchHooks Function({bool transactionId})
        > {
  $$NotificationEventsTableTableManager(_$AppDatabase db, $NotificationEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$NotificationEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$NotificationEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$NotificationEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> sender = const Value.absent(),
                Value<DateTime> receivedAt = const Value.absent(),
                Value<String> contentHash = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> transactionId = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> body = const Value.absent(),
              }) => NotificationEventsCompanion(
                id: id,
                source: source,
                sender: sender,
                receivedAt: receivedAt,
                contentHash: contentHash,
                status: status,
                transactionId: transactionId,
                reason: reason,
                body: body,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String source,
                required String sender,
                required DateTime receivedAt,
                required String contentHash,
                required String status,
                Value<int?> transactionId = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> body = const Value.absent(),
              }) => NotificationEventsCompanion.insert(
                id: id,
                source: source,
                sender: sender,
                receivedAt: receivedAt,
                contentHash: contentHash,
                status: status,
                transactionId: transactionId,
                reason: reason,
                body: body,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$NotificationEventsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({transactionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (transactionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionId,
                                referencedTable: $$NotificationEventsTableReferences._transactionIdTable(db),
                                referencedColumn: $$NotificationEventsTableReferences._transactionIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$NotificationEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationEventsTable,
      NotificationEvent,
      $$NotificationEventsTableFilterComposer,
      $$NotificationEventsTableOrderingComposer,
      $$NotificationEventsTableAnnotationComposer,
      $$NotificationEventsTableCreateCompanionBuilder,
      $$NotificationEventsTableUpdateCompanionBuilder,
      (NotificationEvent, $$NotificationEventsTableReferences),
      NotificationEvent,
      PrefetchHooks Function({bool transactionId})
    >;
typedef $$ImportJobsTableCreateCompanionBuilder =
    ImportJobsCompanion Function({
      Value<int> id,
      required String type,
      required String status,
      required DateTime startedAt,
      Value<DateTime?> finishedAt,
      Value<int> totalItems,
      Value<int> imported,
      Value<int> duplicates,
      Value<int> ignored,
      Value<int> failed,
      Value<String?> error,
    });
typedef $$ImportJobsTableUpdateCompanionBuilder =
    ImportJobsCompanion Function({
      Value<int> id,
      Value<String> type,
      Value<String> status,
      Value<DateTime> startedAt,
      Value<DateTime?> finishedAt,
      Value<int> totalItems,
      Value<int> imported,
      Value<int> duplicates,
      Value<int> ignored,
      Value<int> failed,
      Value<String?> error,
    });

class $$ImportJobsTableFilterComposer extends Composer<_$AppDatabase, $ImportJobsTable> {
  $$ImportJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalItems =>
      $composableBuilder(column: $table.totalItems, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get imported =>
      $composableBuilder(column: $table.imported, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get duplicates =>
      $composableBuilder(column: $table.duplicates, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get ignored =>
      $composableBuilder(column: $table.ignored, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get failed =>
      $composableBuilder(column: $table.failed, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => ColumnFilters(column));
}

class $$ImportJobsTableOrderingComposer extends Composer<_$AppDatabase, $ImportJobsTable> {
  $$ImportJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalItems =>
      $composableBuilder(column: $table.totalItems, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get imported =>
      $composableBuilder(column: $table.imported, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get duplicates =>
      $composableBuilder(column: $table.duplicates, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get ignored =>
      $composableBuilder(column: $table.ignored, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get failed =>
      $composableBuilder(column: $table.failed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => ColumnOrderings(column));
}

class $$ImportJobsTableAnnotationComposer extends Composer<_$AppDatabase, $ImportJobsTable> {
  $$ImportJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type => $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get status => $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt => $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => column);

  GeneratedColumn<int> get totalItems => $composableBuilder(column: $table.totalItems, builder: (column) => column);

  GeneratedColumn<int> get imported => $composableBuilder(column: $table.imported, builder: (column) => column);

  GeneratedColumn<int> get duplicates => $composableBuilder(column: $table.duplicates, builder: (column) => column);

  GeneratedColumn<int> get ignored => $composableBuilder(column: $table.ignored, builder: (column) => column);

  GeneratedColumn<int> get failed => $composableBuilder(column: $table.failed, builder: (column) => column);

  GeneratedColumn<String> get error => $composableBuilder(column: $table.error, builder: (column) => column);
}

class $$ImportJobsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ImportJobsTable,
          ImportJob,
          $$ImportJobsTableFilterComposer,
          $$ImportJobsTableOrderingComposer,
          $$ImportJobsTableAnnotationComposer,
          $$ImportJobsTableCreateCompanionBuilder,
          $$ImportJobsTableUpdateCompanionBuilder,
          (ImportJob, BaseReferences<_$AppDatabase, $ImportJobsTable, ImportJob>),
          ImportJob,
          PrefetchHooks Function()
        > {
  $$ImportJobsTableTableManager(_$AppDatabase db, $ImportJobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ImportJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ImportJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ImportJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<int> totalItems = const Value.absent(),
                Value<int> imported = const Value.absent(),
                Value<int> duplicates = const Value.absent(),
                Value<int> ignored = const Value.absent(),
                Value<int> failed = const Value.absent(),
                Value<String?> error = const Value.absent(),
              }) => ImportJobsCompanion(
                id: id,
                type: type,
                status: status,
                startedAt: startedAt,
                finishedAt: finishedAt,
                totalItems: totalItems,
                imported: imported,
                duplicates: duplicates,
                ignored: ignored,
                failed: failed,
                error: error,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String type,
                required String status,
                required DateTime startedAt,
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<int> totalItems = const Value.absent(),
                Value<int> imported = const Value.absent(),
                Value<int> duplicates = const Value.absent(),
                Value<int> ignored = const Value.absent(),
                Value<int> failed = const Value.absent(),
                Value<String?> error = const Value.absent(),
              }) => ImportJobsCompanion.insert(
                id: id,
                type: type,
                status: status,
                startedAt: startedAt,
                finishedAt: finishedAt,
                totalItems: totalItems,
                imported: imported,
                duplicates: duplicates,
                ignored: ignored,
                failed: failed,
                error: error,
              ),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ImportJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ImportJobsTable,
      ImportJob,
      $$ImportJobsTableFilterComposer,
      $$ImportJobsTableOrderingComposer,
      $$ImportJobsTableAnnotationComposer,
      $$ImportJobsTableCreateCompanionBuilder,
      $$ImportJobsTableUpdateCompanionBuilder,
      (ImportJob, BaseReferences<_$AppDatabase, $ImportJobsTable, ImportJob>),
      ImportJob,
      PrefetchHooks Function()
    >;
typedef $$AuditLogsTableCreateCompanionBuilder =
    AuditLogsCompanion Function({
      Value<int> id,
      required String entityType,
      required int entityId,
      required String action,
      Value<String?> beforeJson,
      Value<String?> afterJson,
      Value<DateTime> at,
    });
typedef $$AuditLogsTableUpdateCompanionBuilder =
    AuditLogsCompanion Function({
      Value<int> id,
      Value<String> entityType,
      Value<int> entityId,
      Value<String> action,
      Value<String?> beforeJson,
      Value<String?> afterJson,
      Value<DateTime> at,
    });

class $$AuditLogsTableFilterComposer extends Composer<_$AppDatabase, $AuditLogsTable> {
  $$AuditLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityType =>
      $composableBuilder(column: $table.entityType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get beforeJson =>
      $composableBuilder(column: $table.beforeJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get afterJson =>
      $composableBuilder(column: $table.afterJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));
}

class $$AuditLogsTableOrderingComposer extends Composer<_$AppDatabase, $AuditLogsTable> {
  $$AuditLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityType =>
      $composableBuilder(column: $table.entityType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get beforeJson =>
      $composableBuilder(column: $table.beforeJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get afterJson =>
      $composableBuilder(column: $table.afterJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));
}

class $$AuditLogsTableAnnotationComposer extends Composer<_$AppDatabase, $AuditLogsTable> {
  $$AuditLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(column: $table.entityType, builder: (column) => column);

  GeneratedColumn<int> get entityId => $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get action => $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get beforeJson => $composableBuilder(column: $table.beforeJson, builder: (column) => column);

  GeneratedColumn<String> get afterJson => $composableBuilder(column: $table.afterJson, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$AuditLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AuditLogsTable,
          AuditLog,
          $$AuditLogsTableFilterComposer,
          $$AuditLogsTableOrderingComposer,
          $$AuditLogsTableAnnotationComposer,
          $$AuditLogsTableCreateCompanionBuilder,
          $$AuditLogsTableUpdateCompanionBuilder,
          (AuditLog, BaseReferences<_$AppDatabase, $AuditLogsTable, AuditLog>),
          AuditLog,
          PrefetchHooks Function()
        > {
  $$AuditLogsTableTableManager(_$AppDatabase db, $AuditLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AuditLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AuditLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AuditLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<int> entityId = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String?> beforeJson = const Value.absent(),
                Value<String?> afterJson = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
              }) => AuditLogsCompanion(
                id: id,
                entityType: entityType,
                entityId: entityId,
                action: action,
                beforeJson: beforeJson,
                afterJson: afterJson,
                at: at,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String entityType,
                required int entityId,
                required String action,
                Value<String?> beforeJson = const Value.absent(),
                Value<String?> afterJson = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
              }) => AuditLogsCompanion.insert(
                id: id,
                entityType: entityType,
                entityId: entityId,
                action: action,
                beforeJson: beforeJson,
                afterJson: afterJson,
                at: at,
              ),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AuditLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AuditLogsTable,
      AuditLog,
      $$AuditLogsTableFilterComposer,
      $$AuditLogsTableOrderingComposer,
      $$AuditLogsTableAnnotationComposer,
      $$AuditLogsTableCreateCompanionBuilder,
      $$AuditLogsTableUpdateCompanionBuilder,
      (AuditLog, BaseReferences<_$AppDatabase, $AuditLogsTable, AuditLog>),
      AuditLog,
      PrefetchHooks Function()
    >;
typedef $$CardDetailsTableCreateCompanionBuilder =
    CardDetailsCompanion Function({
      Value<int> id,
      required int accountId,
      Value<int?> creditLimitPaise,
      Value<int?> statementDay,
      Value<int?> dueDay,
      Value<int?> lastStatementPaise,
      Value<int?> lastMinDuePaise,
      Value<DateTime?> lastStatementAt,
      Value<DateTime?> lastDueDate,
      Value<DateTime?> billPaidAt,
      Value<DateTime> updatedAt,
      Value<String?> uid,
    });
typedef $$CardDetailsTableUpdateCompanionBuilder =
    CardDetailsCompanion Function({
      Value<int> id,
      Value<int> accountId,
      Value<int?> creditLimitPaise,
      Value<int?> statementDay,
      Value<int?> dueDay,
      Value<int?> lastStatementPaise,
      Value<int?> lastMinDuePaise,
      Value<DateTime?> lastStatementAt,
      Value<DateTime?> lastDueDate,
      Value<DateTime?> billPaidAt,
      Value<DateTime> updatedAt,
      Value<String?> uid,
    });

final class $$CardDetailsTableReferences extends BaseReferences<_$AppDatabase, $CardDetailsTable, CardDetail> {
  $$CardDetailsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BankAccountsTable _accountIdTable(_$AppDatabase db) =>
      db.bankAccounts.createAlias('card_details__account_id__bank_accounts__id');

  $$BankAccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<int>('account_id')!;

    final manager = $$BankAccountsTableTableManager($_db, $_db.bankAccounts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$CardDetailsTableFilterComposer extends Composer<_$AppDatabase, $CardDetailsTable> {
  $$CardDetailsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get creditLimitPaise =>
      $composableBuilder(column: $table.creditLimitPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get statementDay =>
      $composableBuilder(column: $table.statementDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dueDay =>
      $composableBuilder(column: $table.dueDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastStatementPaise =>
      $composableBuilder(column: $table.lastStatementPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastMinDuePaise =>
      $composableBuilder(column: $table.lastMinDuePaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastStatementAt =>
      $composableBuilder(column: $table.lastStatementAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastDueDate =>
      $composableBuilder(column: $table.lastDueDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get billPaidAt =>
      $composableBuilder(column: $table.billPaidAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$BankAccountsTableFilterComposer get accountId {
    final $$BankAccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.bankAccounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BankAccountsTableFilterComposer(
            $db: $db,
            $table: $db.bankAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardDetailsTableOrderingComposer extends Composer<_$AppDatabase, $CardDetailsTable> {
  $$CardDetailsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get creditLimitPaise =>
      $composableBuilder(column: $table.creditLimitPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get statementDay =>
      $composableBuilder(column: $table.statementDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dueDay =>
      $composableBuilder(column: $table.dueDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastStatementPaise =>
      $composableBuilder(column: $table.lastStatementPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastMinDuePaise =>
      $composableBuilder(column: $table.lastMinDuePaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastStatementAt =>
      $composableBuilder(column: $table.lastStatementAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastDueDate =>
      $composableBuilder(column: $table.lastDueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get billPaidAt =>
      $composableBuilder(column: $table.billPaidAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$BankAccountsTableOrderingComposer get accountId {
    final $$BankAccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.bankAccounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BankAccountsTableOrderingComposer(
            $db: $db,
            $table: $db.bankAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardDetailsTableAnnotationComposer extends Composer<_$AppDatabase, $CardDetailsTable> {
  $$CardDetailsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get creditLimitPaise =>
      $composableBuilder(column: $table.creditLimitPaise, builder: (column) => column);

  GeneratedColumn<int> get statementDay => $composableBuilder(column: $table.statementDay, builder: (column) => column);

  GeneratedColumn<int> get dueDay => $composableBuilder(column: $table.dueDay, builder: (column) => column);

  GeneratedColumn<int> get lastStatementPaise =>
      $composableBuilder(column: $table.lastStatementPaise, builder: (column) => column);

  GeneratedColumn<int> get lastMinDuePaise =>
      $composableBuilder(column: $table.lastMinDuePaise, builder: (column) => column);

  GeneratedColumn<DateTime> get lastStatementAt =>
      $composableBuilder(column: $table.lastStatementAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastDueDate =>
      $composableBuilder(column: $table.lastDueDate, builder: (column) => column);

  GeneratedColumn<DateTime> get billPaidAt =>
      $composableBuilder(column: $table.billPaidAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$BankAccountsTableAnnotationComposer get accountId {
    final $$BankAccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.bankAccounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BankAccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.bankAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardDetailsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CardDetailsTable,
          CardDetail,
          $$CardDetailsTableFilterComposer,
          $$CardDetailsTableOrderingComposer,
          $$CardDetailsTableAnnotationComposer,
          $$CardDetailsTableCreateCompanionBuilder,
          $$CardDetailsTableUpdateCompanionBuilder,
          (CardDetail, $$CardDetailsTableReferences),
          CardDetail,
          PrefetchHooks Function({bool accountId})
        > {
  $$CardDetailsTableTableManager(_$AppDatabase db, $CardDetailsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CardDetailsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CardDetailsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CardDetailsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> accountId = const Value.absent(),
                Value<int?> creditLimitPaise = const Value.absent(),
                Value<int?> statementDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<int?> lastStatementPaise = const Value.absent(),
                Value<int?> lastMinDuePaise = const Value.absent(),
                Value<DateTime?> lastStatementAt = const Value.absent(),
                Value<DateTime?> lastDueDate = const Value.absent(),
                Value<DateTime?> billPaidAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => CardDetailsCompanion(
                id: id,
                accountId: accountId,
                creditLimitPaise: creditLimitPaise,
                statementDay: statementDay,
                dueDay: dueDay,
                lastStatementPaise: lastStatementPaise,
                lastMinDuePaise: lastMinDuePaise,
                lastStatementAt: lastStatementAt,
                lastDueDate: lastDueDate,
                billPaidAt: billPaidAt,
                updatedAt: updatedAt,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int accountId,
                Value<int?> creditLimitPaise = const Value.absent(),
                Value<int?> statementDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<int?> lastStatementPaise = const Value.absent(),
                Value<int?> lastMinDuePaise = const Value.absent(),
                Value<DateTime?> lastStatementAt = const Value.absent(),
                Value<DateTime?> lastDueDate = const Value.absent(),
                Value<DateTime?> billPaidAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => CardDetailsCompanion.insert(
                id: id,
                accountId: accountId,
                creditLimitPaise: creditLimitPaise,
                statementDay: statementDay,
                dueDay: dueDay,
                lastStatementPaise: lastStatementPaise,
                lastMinDuePaise: lastMinDuePaise,
                lastStatementAt: lastStatementAt,
                lastDueDate: lastDueDate,
                billPaidAt: billPaidAt,
                updatedAt: updatedAt,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$CardDetailsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.accountId,
                                referencedTable: $$CardDetailsTableReferences._accountIdTable(db),
                                referencedColumn: $$CardDetailsTableReferences._accountIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CardDetailsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CardDetailsTable,
      CardDetail,
      $$CardDetailsTableFilterComposer,
      $$CardDetailsTableOrderingComposer,
      $$CardDetailsTableAnnotationComposer,
      $$CardDetailsTableCreateCompanionBuilder,
      $$CardDetailsTableUpdateCompanionBuilder,
      (CardDetail, $$CardDetailsTableReferences),
      CardDetail,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$BalanceSnapshotsTableCreateCompanionBuilder =
    BalanceSnapshotsCompanion Function({
      Value<int> id,
      required int accountId,
      required int balancePaise,
      Value<String> kind,
      required DateTime at,
      Value<String> source,
      Value<String?> uid,
    });
typedef $$BalanceSnapshotsTableUpdateCompanionBuilder =
    BalanceSnapshotsCompanion Function({
      Value<int> id,
      Value<int> accountId,
      Value<int> balancePaise,
      Value<String> kind,
      Value<DateTime> at,
      Value<String> source,
      Value<String?> uid,
    });

final class $$BalanceSnapshotsTableReferences
    extends BaseReferences<_$AppDatabase, $BalanceSnapshotsTable, BalanceSnapshot> {
  $$BalanceSnapshotsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BankAccountsTable _accountIdTable(_$AppDatabase db) =>
      db.bankAccounts.createAlias('balance_snapshots__account_id__bank_accounts__id');

  $$BankAccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<int>('account_id')!;

    final manager = $$BankAccountsTableTableManager($_db, $_db.bankAccounts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$BalanceSnapshotsTableFilterComposer extends Composer<_$AppDatabase, $BalanceSnapshotsTable> {
  $$BalanceSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get balancePaise =>
      $composableBuilder(column: $table.balancePaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => ColumnFilters(column));

  $$BankAccountsTableFilterComposer get accountId {
    final $$BankAccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.bankAccounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BankAccountsTableFilterComposer(
            $db: $db,
            $table: $db.bankAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BalanceSnapshotsTableOrderingComposer extends Composer<_$AppDatabase, $BalanceSnapshotsTable> {
  $$BalanceSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get balancePaise =>
      $composableBuilder(column: $table.balancePaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => ColumnOrderings(column));

  $$BankAccountsTableOrderingComposer get accountId {
    final $$BankAccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.bankAccounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BankAccountsTableOrderingComposer(
            $db: $db,
            $table: $db.bankAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BalanceSnapshotsTableAnnotationComposer extends Composer<_$AppDatabase, $BalanceSnapshotsTable> {
  $$BalanceSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get balancePaise => $composableBuilder(column: $table.balancePaise, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get uid => $composableBuilder(column: $table.uid, builder: (column) => column);

  $$BankAccountsTableAnnotationComposer get accountId {
    final $$BankAccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.bankAccounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BankAccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.bankAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BalanceSnapshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BalanceSnapshotsTable,
          BalanceSnapshot,
          $$BalanceSnapshotsTableFilterComposer,
          $$BalanceSnapshotsTableOrderingComposer,
          $$BalanceSnapshotsTableAnnotationComposer,
          $$BalanceSnapshotsTableCreateCompanionBuilder,
          $$BalanceSnapshotsTableUpdateCompanionBuilder,
          (BalanceSnapshot, $$BalanceSnapshotsTableReferences),
          BalanceSnapshot,
          PrefetchHooks Function({bool accountId})
        > {
  $$BalanceSnapshotsTableTableManager(_$AppDatabase db, $BalanceSnapshotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BalanceSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BalanceSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BalanceSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> accountId = const Value.absent(),
                Value<int> balancePaise = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => BalanceSnapshotsCompanion(
                id: id,
                accountId: accountId,
                balancePaise: balancePaise,
                kind: kind,
                at: at,
                source: source,
                uid: uid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int accountId,
                required int balancePaise,
                Value<String> kind = const Value.absent(),
                required DateTime at,
                Value<String> source = const Value.absent(),
                Value<String?> uid = const Value.absent(),
              }) => BalanceSnapshotsCompanion.insert(
                id: id,
                accountId: accountId,
                balancePaise: balancePaise,
                kind: kind,
                at: at,
                source: source,
                uid: uid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$BalanceSnapshotsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.accountId,
                                referencedTable: $$BalanceSnapshotsTableReferences._accountIdTable(db),
                                referencedColumn: $$BalanceSnapshotsTableReferences._accountIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BalanceSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BalanceSnapshotsTable,
      BalanceSnapshot,
      $$BalanceSnapshotsTableFilterComposer,
      $$BalanceSnapshotsTableOrderingComposer,
      $$BalanceSnapshotsTableAnnotationComposer,
      $$BalanceSnapshotsTableCreateCompanionBuilder,
      $$BalanceSnapshotsTableUpdateCompanionBuilder,
      (BalanceSnapshot, $$BalanceSnapshotsTableReferences),
      BalanceSnapshot,
      PrefetchHooks Function({bool accountId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BankAccountsTableTableManager get bankAccounts => $$BankAccountsTableTableManager(_db, _db.bankAccounts);
  $$CategoriesTableTableManager get categories => $$CategoriesTableTableManager(_db, _db.categories);
  $$MerchantsTableTableManager get merchants => $$MerchantsTableTableManager(_db, _db.merchants);
  $$MerchantAliasesTableTableManager get merchantAliases =>
      $$MerchantAliasesTableTableManager(_db, _db.merchantAliases);
  $$TransactionsTableTableManager get transactions => $$TransactionsTableTableManager(_db, _db.transactions);
  $$TransactionSplitsTableTableManager get transactionSplits =>
      $$TransactionSplitsTableTableManager(_db, _db.transactionSplits);
  $$KhataContactsTableTableManager get khataContacts => $$KhataContactsTableTableManager(_db, _db.khataContacts);
  $$KhataEntriesTableTableManager get khataEntries => $$KhataEntriesTableTableManager(_db, _db.khataEntries);
  $$KhataAdjustmentsTableTableManager get khataAdjustments =>
      $$KhataAdjustmentsTableTableManager(_db, _db.khataAdjustments);
  $$SettlementsTableTableManager get settlements => $$SettlementsTableTableManager(_db, _db.settlements);
  $$AttachmentsTableTableManager get attachments => $$AttachmentsTableTableManager(_db, _db.attachments);
  $$BudgetsTableTableManager get budgets => $$BudgetsTableTableManager(_db, _db.budgets);
  $$AppSettingsTableTableManager get appSettings => $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$NotificationEventsTableTableManager get notificationEvents =>
      $$NotificationEventsTableTableManager(_db, _db.notificationEvents);
  $$ImportJobsTableTableManager get importJobs => $$ImportJobsTableTableManager(_db, _db.importJobs);
  $$AuditLogsTableTableManager get auditLogs => $$AuditLogsTableTableManager(_db, _db.auditLogs);
  $$CardDetailsTableTableManager get cardDetails => $$CardDetailsTableTableManager(_db, _db.cardDetails);
  $$BalanceSnapshotsTableTableManager get balanceSnapshots =>
      $$BalanceSnapshotsTableTableManager(_db, _db.balanceSnapshots);
}
