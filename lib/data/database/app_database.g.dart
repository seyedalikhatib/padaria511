// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ProductsTable extends Products with TableInfo<$ProductsTable, Product> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scaleCodeMeta = const VerificationMeta(
    'scaleCode',
  );
  @override
  late final GeneratedColumn<String> scaleCode = GeneratedColumn<String>(
    'scale_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subCategoryMeta = const VerificationMeta(
    'subCategory',
  );
  @override
  late final GeneratedColumn<String> subCategory = GeneratedColumn<String>(
    'sub_category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _postOpenCodeMeta = const VerificationMeta(
    'postOpenCode',
  );
  @override
  late final GeneratedColumn<String> postOpenCode = GeneratedColumn<String>(
    'post_open_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _postOpenValidityDaysMeta =
      const VerificationMeta('postOpenValidityDays');
  @override
  late final GeneratedColumn<int> postOpenValidityDays = GeneratedColumn<int>(
    'post_open_validity_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(15),
  );
  static const VerificationMeta _shelfLifeHoursMeta = const VerificationMeta(
    'shelfLifeHours',
  );
  @override
  late final GeneratedColumn<int> shelfLifeHours = GeneratedColumn<int>(
    'shelf_life_hours',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(24),
  );
  static const VerificationMeta _unitsPerPackMeta = const VerificationMeta(
    'unitsPerPack',
  );
  @override
  late final GeneratedColumn<int> unitsPerPack = GeneratedColumn<int>(
    'units_per_pack',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _packagingTypeMeta = const VerificationMeta(
    'packagingType',
  );
  @override
  late final GeneratedColumn<String> packagingType = GeneratedColumn<String>(
    'packaging_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packagingFractionMeta = const VerificationMeta(
    'packagingFraction',
  );
  @override
  late final GeneratedColumn<double> packagingFraction =
      GeneratedColumn<double>(
        'packaging_fraction',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        defaultValue: const Constant(1.0),
      );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bagWeightGramsMeta = const VerificationMeta(
    'bagWeightGrams',
  );
  @override
  late final GeneratedColumn<int> bagWeightGrams = GeneratedColumn<int>(
    'bag_weight_grams',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bakingGroupMeta = const VerificationMeta(
    'bakingGroup',
  );
  @override
  late final GeneratedColumn<String> bakingGroup = GeneratedColumn<String>(
    'baking_group',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thawMinutesMeta = const VerificationMeta(
    'thawMinutes',
  );
  @override
  late final GeneratedColumn<int> thawMinutes = GeneratedColumn<int>(
    'thaw_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _bakeMinutesMeta = const VerificationMeta(
    'bakeMinutes',
  );
  @override
  late final GeneratedColumn<int> bakeMinutes = GeneratedColumn<int>(
    'bake_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _bakeTempCMeta = const VerificationMeta(
    'bakeTempC',
  );
  @override
  late final GeneratedColumn<int> bakeTempC = GeneratedColumn<int>(
    'bake_temp_c',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(180),
  );
  static const VerificationMeta _steamCountMeta = const VerificationMeta(
    'steamCount',
  );
  @override
  late final GeneratedColumn<int> steamCount = GeneratedColumn<int>(
    'steam_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _coolingMinutesMeta = const VerificationMeta(
    'coolingMinutes',
  );
  @override
  late final GeneratedColumn<int> coolingMinutes = GeneratedColumn<int>(
    'cooling_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(15),
  );
  static const VerificationMeta _packMinutesMeta = const VerificationMeta(
    'packMinutes',
  );
  @override
  late final GeneratedColumn<int> packMinutes = GeneratedColumn<int>(
    'pack_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _qtyPadariaFechadosMeta =
      const VerificationMeta('qtyPadariaFechados');
  @override
  late final GeneratedColumn<int> qtyPadariaFechados = GeneratedColumn<int>(
    'qty_padaria_fechados',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _qtyReservaBrancoMeta = const VerificationMeta(
    'qtyReservaBranco',
  );
  @override
  late final GeneratedColumn<int> qtyReservaBranco = GeneratedColumn<int>(
    'qty_reserva_branco',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _qtyReservaVidroMeta = const VerificationMeta(
    'qtyReservaVidro',
  );
  @override
  late final GeneratedColumn<int> qtyReservaVidro = GeneratedColumn<int>(
    'qty_reserva_vidro',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isOutOfStockMeta = const VerificationMeta(
    'isOutOfStock',
  );
  @override
  late final GeneratedColumn<bool> isOutOfStock = GeneratedColumn<bool>(
    'is_out_of_stock',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_out_of_stock" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scaleCode,
    name,
    brand,
    category,
    subCategory,
    postOpenCode,
    postOpenValidityDays,
    shelfLifeHours,
    unitsPerPack,
    packagingType,
    packagingFraction,
    barcode,
    bagWeightGrams,
    bakingGroup,
    thawMinutes,
    bakeMinutes,
    bakeTempC,
    steamCount,
    coolingMinutes,
    packMinutes,
    qtyPadariaFechados,
    qtyReservaBranco,
    qtyReservaVidro,
    isActive,
    isOutOfStock,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'products';
  @override
  VerificationContext validateIntegrity(
    Insertable<Product> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('scale_code')) {
      context.handle(
        _scaleCodeMeta,
        scaleCode.isAcceptableOrUnknown(data['scale_code']!, _scaleCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_scaleCodeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    } else if (isInserting) {
      context.missing(_brandMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('sub_category')) {
      context.handle(
        _subCategoryMeta,
        subCategory.isAcceptableOrUnknown(
          data['sub_category']!,
          _subCategoryMeta,
        ),
      );
    }
    if (data.containsKey('post_open_code')) {
      context.handle(
        _postOpenCodeMeta,
        postOpenCode.isAcceptableOrUnknown(
          data['post_open_code']!,
          _postOpenCodeMeta,
        ),
      );
    }
    if (data.containsKey('post_open_validity_days')) {
      context.handle(
        _postOpenValidityDaysMeta,
        postOpenValidityDays.isAcceptableOrUnknown(
          data['post_open_validity_days']!,
          _postOpenValidityDaysMeta,
        ),
      );
    }
    if (data.containsKey('shelf_life_hours')) {
      context.handle(
        _shelfLifeHoursMeta,
        shelfLifeHours.isAcceptableOrUnknown(
          data['shelf_life_hours']!,
          _shelfLifeHoursMeta,
        ),
      );
    }
    if (data.containsKey('units_per_pack')) {
      context.handle(
        _unitsPerPackMeta,
        unitsPerPack.isAcceptableOrUnknown(
          data['units_per_pack']!,
          _unitsPerPackMeta,
        ),
      );
    }
    if (data.containsKey('packaging_type')) {
      context.handle(
        _packagingTypeMeta,
        packagingType.isAcceptableOrUnknown(
          data['packaging_type']!,
          _packagingTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_packagingTypeMeta);
    }
    if (data.containsKey('packaging_fraction')) {
      context.handle(
        _packagingFractionMeta,
        packagingFraction.isAcceptableOrUnknown(
          data['packaging_fraction']!,
          _packagingFractionMeta,
        ),
      );
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('bag_weight_grams')) {
      context.handle(
        _bagWeightGramsMeta,
        bagWeightGrams.isAcceptableOrUnknown(
          data['bag_weight_grams']!,
          _bagWeightGramsMeta,
        ),
      );
    }
    if (data.containsKey('baking_group')) {
      context.handle(
        _bakingGroupMeta,
        bakingGroup.isAcceptableOrUnknown(
          data['baking_group']!,
          _bakingGroupMeta,
        ),
      );
    }
    if (data.containsKey('thaw_minutes')) {
      context.handle(
        _thawMinutesMeta,
        thawMinutes.isAcceptableOrUnknown(
          data['thaw_minutes']!,
          _thawMinutesMeta,
        ),
      );
    }
    if (data.containsKey('bake_minutes')) {
      context.handle(
        _bakeMinutesMeta,
        bakeMinutes.isAcceptableOrUnknown(
          data['bake_minutes']!,
          _bakeMinutesMeta,
        ),
      );
    }
    if (data.containsKey('bake_temp_c')) {
      context.handle(
        _bakeTempCMeta,
        bakeTempC.isAcceptableOrUnknown(data['bake_temp_c']!, _bakeTempCMeta),
      );
    }
    if (data.containsKey('steam_count')) {
      context.handle(
        _steamCountMeta,
        steamCount.isAcceptableOrUnknown(data['steam_count']!, _steamCountMeta),
      );
    }
    if (data.containsKey('cooling_minutes')) {
      context.handle(
        _coolingMinutesMeta,
        coolingMinutes.isAcceptableOrUnknown(
          data['cooling_minutes']!,
          _coolingMinutesMeta,
        ),
      );
    }
    if (data.containsKey('pack_minutes')) {
      context.handle(
        _packMinutesMeta,
        packMinutes.isAcceptableOrUnknown(
          data['pack_minutes']!,
          _packMinutesMeta,
        ),
      );
    }
    if (data.containsKey('qty_padaria_fechados')) {
      context.handle(
        _qtyPadariaFechadosMeta,
        qtyPadariaFechados.isAcceptableOrUnknown(
          data['qty_padaria_fechados']!,
          _qtyPadariaFechadosMeta,
        ),
      );
    }
    if (data.containsKey('qty_reserva_branco')) {
      context.handle(
        _qtyReservaBrancoMeta,
        qtyReservaBranco.isAcceptableOrUnknown(
          data['qty_reserva_branco']!,
          _qtyReservaBrancoMeta,
        ),
      );
    }
    if (data.containsKey('qty_reserva_vidro')) {
      context.handle(
        _qtyReservaVidroMeta,
        qtyReservaVidro.isAcceptableOrUnknown(
          data['qty_reserva_vidro']!,
          _qtyReservaVidroMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('is_out_of_stock')) {
      context.handle(
        _isOutOfStockMeta,
        isOutOfStock.isAcceptableOrUnknown(
          data['is_out_of_stock']!,
          _isOutOfStockMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Product map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Product(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scaleCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scale_code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      subCategory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sub_category'],
      )!,
      postOpenCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}post_open_code'],
      ),
      postOpenValidityDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}post_open_validity_days'],
      )!,
      shelfLifeHours: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}shelf_life_hours'],
      )!,
      unitsPerPack: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}units_per_pack'],
      )!,
      packagingType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}packaging_type'],
      )!,
      packagingFraction: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}packaging_fraction'],
      )!,
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      bagWeightGrams: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bag_weight_grams'],
      ),
      bakingGroup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}baking_group'],
      ),
      thawMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}thaw_minutes'],
      )!,
      bakeMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bake_minutes'],
      )!,
      bakeTempC: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bake_temp_c'],
      )!,
      steamCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}steam_count'],
      )!,
      coolingMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cooling_minutes'],
      )!,
      packMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pack_minutes'],
      )!,
      qtyPadariaFechados: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qty_padaria_fechados'],
      )!,
      qtyReservaBranco: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qty_reserva_branco'],
      )!,
      qtyReservaVidro: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qty_reserva_vidro'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      isOutOfStock: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_out_of_stock'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ProductsTable createAlias(String alias) {
    return $ProductsTable(attachedDatabase, alias);
  }
}

class Product extends DataClass implements Insertable<Product> {
  final String id;
  final String scaleCode;
  final String name;
  final String brand;
  final String category;
  final String subCategory;
  final String? postOpenCode;
  final int postOpenValidityDays;
  final int shelfLifeHours;
  final int unitsPerPack;
  final String packagingType;
  final double packagingFraction;
  final String? barcode;
  final int? bagWeightGrams;
  final String? bakingGroup;
  final int thawMinutes;
  final int bakeMinutes;
  final int bakeTempC;
  final int steamCount;
  final int coolingMinutes;
  final int packMinutes;
  final int qtyPadariaFechados;
  final int qtyReservaBranco;
  final int qtyReservaVidro;
  final bool isActive;
  final bool isOutOfStock;
  final DateTime updatedAt;
  const Product({
    required this.id,
    required this.scaleCode,
    required this.name,
    required this.brand,
    required this.category,
    required this.subCategory,
    this.postOpenCode,
    required this.postOpenValidityDays,
    required this.shelfLifeHours,
    required this.unitsPerPack,
    required this.packagingType,
    required this.packagingFraction,
    this.barcode,
    this.bagWeightGrams,
    this.bakingGroup,
    required this.thawMinutes,
    required this.bakeMinutes,
    required this.bakeTempC,
    required this.steamCount,
    required this.coolingMinutes,
    required this.packMinutes,
    required this.qtyPadariaFechados,
    required this.qtyReservaBranco,
    required this.qtyReservaVidro,
    required this.isActive,
    required this.isOutOfStock,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['scale_code'] = Variable<String>(scaleCode);
    map['name'] = Variable<String>(name);
    map['brand'] = Variable<String>(brand);
    map['category'] = Variable<String>(category);
    map['sub_category'] = Variable<String>(subCategory);
    if (!nullToAbsent || postOpenCode != null) {
      map['post_open_code'] = Variable<String>(postOpenCode);
    }
    map['post_open_validity_days'] = Variable<int>(postOpenValidityDays);
    map['shelf_life_hours'] = Variable<int>(shelfLifeHours);
    map['units_per_pack'] = Variable<int>(unitsPerPack);
    map['packaging_type'] = Variable<String>(packagingType);
    map['packaging_fraction'] = Variable<double>(packagingFraction);
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    if (!nullToAbsent || bagWeightGrams != null) {
      map['bag_weight_grams'] = Variable<int>(bagWeightGrams);
    }
    if (!nullToAbsent || bakingGroup != null) {
      map['baking_group'] = Variable<String>(bakingGroup);
    }
    map['thaw_minutes'] = Variable<int>(thawMinutes);
    map['bake_minutes'] = Variable<int>(bakeMinutes);
    map['bake_temp_c'] = Variable<int>(bakeTempC);
    map['steam_count'] = Variable<int>(steamCount);
    map['cooling_minutes'] = Variable<int>(coolingMinutes);
    map['pack_minutes'] = Variable<int>(packMinutes);
    map['qty_padaria_fechados'] = Variable<int>(qtyPadariaFechados);
    map['qty_reserva_branco'] = Variable<int>(qtyReservaBranco);
    map['qty_reserva_vidro'] = Variable<int>(qtyReservaVidro);
    map['is_active'] = Variable<bool>(isActive);
    map['is_out_of_stock'] = Variable<bool>(isOutOfStock);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ProductsCompanion toCompanion(bool nullToAbsent) {
    return ProductsCompanion(
      id: Value(id),
      scaleCode: Value(scaleCode),
      name: Value(name),
      brand: Value(brand),
      category: Value(category),
      subCategory: Value(subCategory),
      postOpenCode: postOpenCode == null && nullToAbsent
          ? const Value.absent()
          : Value(postOpenCode),
      postOpenValidityDays: Value(postOpenValidityDays),
      shelfLifeHours: Value(shelfLifeHours),
      unitsPerPack: Value(unitsPerPack),
      packagingType: Value(packagingType),
      packagingFraction: Value(packagingFraction),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      bagWeightGrams: bagWeightGrams == null && nullToAbsent
          ? const Value.absent()
          : Value(bagWeightGrams),
      bakingGroup: bakingGroup == null && nullToAbsent
          ? const Value.absent()
          : Value(bakingGroup),
      thawMinutes: Value(thawMinutes),
      bakeMinutes: Value(bakeMinutes),
      bakeTempC: Value(bakeTempC),
      steamCount: Value(steamCount),
      coolingMinutes: Value(coolingMinutes),
      packMinutes: Value(packMinutes),
      qtyPadariaFechados: Value(qtyPadariaFechados),
      qtyReservaBranco: Value(qtyReservaBranco),
      qtyReservaVidro: Value(qtyReservaVidro),
      isActive: Value(isActive),
      isOutOfStock: Value(isOutOfStock),
      updatedAt: Value(updatedAt),
    );
  }

  factory Product.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Product(
      id: serializer.fromJson<String>(json['id']),
      scaleCode: serializer.fromJson<String>(json['scaleCode']),
      name: serializer.fromJson<String>(json['name']),
      brand: serializer.fromJson<String>(json['brand']),
      category: serializer.fromJson<String>(json['category']),
      subCategory: serializer.fromJson<String>(json['subCategory']),
      postOpenCode: serializer.fromJson<String?>(json['postOpenCode']),
      postOpenValidityDays: serializer.fromJson<int>(
        json['postOpenValidityDays'],
      ),
      shelfLifeHours: serializer.fromJson<int>(json['shelfLifeHours']),
      unitsPerPack: serializer.fromJson<int>(json['unitsPerPack']),
      packagingType: serializer.fromJson<String>(json['packagingType']),
      packagingFraction: serializer.fromJson<double>(json['packagingFraction']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      bagWeightGrams: serializer.fromJson<int?>(json['bagWeightGrams']),
      bakingGroup: serializer.fromJson<String?>(json['bakingGroup']),
      thawMinutes: serializer.fromJson<int>(json['thawMinutes']),
      bakeMinutes: serializer.fromJson<int>(json['bakeMinutes']),
      bakeTempC: serializer.fromJson<int>(json['bakeTempC']),
      steamCount: serializer.fromJson<int>(json['steamCount']),
      coolingMinutes: serializer.fromJson<int>(json['coolingMinutes']),
      packMinutes: serializer.fromJson<int>(json['packMinutes']),
      qtyPadariaFechados: serializer.fromJson<int>(json['qtyPadariaFechados']),
      qtyReservaBranco: serializer.fromJson<int>(json['qtyReservaBranco']),
      qtyReservaVidro: serializer.fromJson<int>(json['qtyReservaVidro']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      isOutOfStock: serializer.fromJson<bool>(json['isOutOfStock']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scaleCode': serializer.toJson<String>(scaleCode),
      'name': serializer.toJson<String>(name),
      'brand': serializer.toJson<String>(brand),
      'category': serializer.toJson<String>(category),
      'subCategory': serializer.toJson<String>(subCategory),
      'postOpenCode': serializer.toJson<String?>(postOpenCode),
      'postOpenValidityDays': serializer.toJson<int>(postOpenValidityDays),
      'shelfLifeHours': serializer.toJson<int>(shelfLifeHours),
      'unitsPerPack': serializer.toJson<int>(unitsPerPack),
      'packagingType': serializer.toJson<String>(packagingType),
      'packagingFraction': serializer.toJson<double>(packagingFraction),
      'barcode': serializer.toJson<String?>(barcode),
      'bagWeightGrams': serializer.toJson<int?>(bagWeightGrams),
      'bakingGroup': serializer.toJson<String?>(bakingGroup),
      'thawMinutes': serializer.toJson<int>(thawMinutes),
      'bakeMinutes': serializer.toJson<int>(bakeMinutes),
      'bakeTempC': serializer.toJson<int>(bakeTempC),
      'steamCount': serializer.toJson<int>(steamCount),
      'coolingMinutes': serializer.toJson<int>(coolingMinutes),
      'packMinutes': serializer.toJson<int>(packMinutes),
      'qtyPadariaFechados': serializer.toJson<int>(qtyPadariaFechados),
      'qtyReservaBranco': serializer.toJson<int>(qtyReservaBranco),
      'qtyReservaVidro': serializer.toJson<int>(qtyReservaVidro),
      'isActive': serializer.toJson<bool>(isActive),
      'isOutOfStock': serializer.toJson<bool>(isOutOfStock),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Product copyWith({
    String? id,
    String? scaleCode,
    String? name,
    String? brand,
    String? category,
    String? subCategory,
    Value<String?> postOpenCode = const Value.absent(),
    int? postOpenValidityDays,
    int? shelfLifeHours,
    int? unitsPerPack,
    String? packagingType,
    double? packagingFraction,
    Value<String?> barcode = const Value.absent(),
    Value<int?> bagWeightGrams = const Value.absent(),
    Value<String?> bakingGroup = const Value.absent(),
    int? thawMinutes,
    int? bakeMinutes,
    int? bakeTempC,
    int? steamCount,
    int? coolingMinutes,
    int? packMinutes,
    int? qtyPadariaFechados,
    int? qtyReservaBranco,
    int? qtyReservaVidro,
    bool? isActive,
    bool? isOutOfStock,
    DateTime? updatedAt,
  }) => Product(
    id: id ?? this.id,
    scaleCode: scaleCode ?? this.scaleCode,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    category: category ?? this.category,
    subCategory: subCategory ?? this.subCategory,
    postOpenCode: postOpenCode.present ? postOpenCode.value : this.postOpenCode,
    postOpenValidityDays: postOpenValidityDays ?? this.postOpenValidityDays,
    shelfLifeHours: shelfLifeHours ?? this.shelfLifeHours,
    unitsPerPack: unitsPerPack ?? this.unitsPerPack,
    packagingType: packagingType ?? this.packagingType,
    packagingFraction: packagingFraction ?? this.packagingFraction,
    barcode: barcode.present ? barcode.value : this.barcode,
    bagWeightGrams: bagWeightGrams.present
        ? bagWeightGrams.value
        : this.bagWeightGrams,
    bakingGroup: bakingGroup.present ? bakingGroup.value : this.bakingGroup,
    thawMinutes: thawMinutes ?? this.thawMinutes,
    bakeMinutes: bakeMinutes ?? this.bakeMinutes,
    bakeTempC: bakeTempC ?? this.bakeTempC,
    steamCount: steamCount ?? this.steamCount,
    coolingMinutes: coolingMinutes ?? this.coolingMinutes,
    packMinutes: packMinutes ?? this.packMinutes,
    qtyPadariaFechados: qtyPadariaFechados ?? this.qtyPadariaFechados,
    qtyReservaBranco: qtyReservaBranco ?? this.qtyReservaBranco,
    qtyReservaVidro: qtyReservaVidro ?? this.qtyReservaVidro,
    isActive: isActive ?? this.isActive,
    isOutOfStock: isOutOfStock ?? this.isOutOfStock,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Product copyWithCompanion(ProductsCompanion data) {
    return Product(
      id: data.id.present ? data.id.value : this.id,
      scaleCode: data.scaleCode.present ? data.scaleCode.value : this.scaleCode,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      category: data.category.present ? data.category.value : this.category,
      subCategory: data.subCategory.present
          ? data.subCategory.value
          : this.subCategory,
      postOpenCode: data.postOpenCode.present
          ? data.postOpenCode.value
          : this.postOpenCode,
      postOpenValidityDays: data.postOpenValidityDays.present
          ? data.postOpenValidityDays.value
          : this.postOpenValidityDays,
      shelfLifeHours: data.shelfLifeHours.present
          ? data.shelfLifeHours.value
          : this.shelfLifeHours,
      unitsPerPack: data.unitsPerPack.present
          ? data.unitsPerPack.value
          : this.unitsPerPack,
      packagingType: data.packagingType.present
          ? data.packagingType.value
          : this.packagingType,
      packagingFraction: data.packagingFraction.present
          ? data.packagingFraction.value
          : this.packagingFraction,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      bagWeightGrams: data.bagWeightGrams.present
          ? data.bagWeightGrams.value
          : this.bagWeightGrams,
      bakingGroup: data.bakingGroup.present
          ? data.bakingGroup.value
          : this.bakingGroup,
      thawMinutes: data.thawMinutes.present
          ? data.thawMinutes.value
          : this.thawMinutes,
      bakeMinutes: data.bakeMinutes.present
          ? data.bakeMinutes.value
          : this.bakeMinutes,
      bakeTempC: data.bakeTempC.present ? data.bakeTempC.value : this.bakeTempC,
      steamCount: data.steamCount.present
          ? data.steamCount.value
          : this.steamCount,
      coolingMinutes: data.coolingMinutes.present
          ? data.coolingMinutes.value
          : this.coolingMinutes,
      packMinutes: data.packMinutes.present
          ? data.packMinutes.value
          : this.packMinutes,
      qtyPadariaFechados: data.qtyPadariaFechados.present
          ? data.qtyPadariaFechados.value
          : this.qtyPadariaFechados,
      qtyReservaBranco: data.qtyReservaBranco.present
          ? data.qtyReservaBranco.value
          : this.qtyReservaBranco,
      qtyReservaVidro: data.qtyReservaVidro.present
          ? data.qtyReservaVidro.value
          : this.qtyReservaVidro,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      isOutOfStock: data.isOutOfStock.present
          ? data.isOutOfStock.value
          : this.isOutOfStock,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Product(')
          ..write('id: $id, ')
          ..write('scaleCode: $scaleCode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('category: $category, ')
          ..write('subCategory: $subCategory, ')
          ..write('postOpenCode: $postOpenCode, ')
          ..write('postOpenValidityDays: $postOpenValidityDays, ')
          ..write('shelfLifeHours: $shelfLifeHours, ')
          ..write('unitsPerPack: $unitsPerPack, ')
          ..write('packagingType: $packagingType, ')
          ..write('packagingFraction: $packagingFraction, ')
          ..write('barcode: $barcode, ')
          ..write('bagWeightGrams: $bagWeightGrams, ')
          ..write('bakingGroup: $bakingGroup, ')
          ..write('thawMinutes: $thawMinutes, ')
          ..write('bakeMinutes: $bakeMinutes, ')
          ..write('bakeTempC: $bakeTempC, ')
          ..write('steamCount: $steamCount, ')
          ..write('coolingMinutes: $coolingMinutes, ')
          ..write('packMinutes: $packMinutes, ')
          ..write('qtyPadariaFechados: $qtyPadariaFechados, ')
          ..write('qtyReservaBranco: $qtyReservaBranco, ')
          ..write('qtyReservaVidro: $qtyReservaVidro, ')
          ..write('isActive: $isActive, ')
          ..write('isOutOfStock: $isOutOfStock, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    scaleCode,
    name,
    brand,
    category,
    subCategory,
    postOpenCode,
    postOpenValidityDays,
    shelfLifeHours,
    unitsPerPack,
    packagingType,
    packagingFraction,
    barcode,
    bagWeightGrams,
    bakingGroup,
    thawMinutes,
    bakeMinutes,
    bakeTempC,
    steamCount,
    coolingMinutes,
    packMinutes,
    qtyPadariaFechados,
    qtyReservaBranco,
    qtyReservaVidro,
    isActive,
    isOutOfStock,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Product &&
          other.id == this.id &&
          other.scaleCode == this.scaleCode &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.category == this.category &&
          other.subCategory == this.subCategory &&
          other.postOpenCode == this.postOpenCode &&
          other.postOpenValidityDays == this.postOpenValidityDays &&
          other.shelfLifeHours == this.shelfLifeHours &&
          other.unitsPerPack == this.unitsPerPack &&
          other.packagingType == this.packagingType &&
          other.packagingFraction == this.packagingFraction &&
          other.barcode == this.barcode &&
          other.bagWeightGrams == this.bagWeightGrams &&
          other.bakingGroup == this.bakingGroup &&
          other.thawMinutes == this.thawMinutes &&
          other.bakeMinutes == this.bakeMinutes &&
          other.bakeTempC == this.bakeTempC &&
          other.steamCount == this.steamCount &&
          other.coolingMinutes == this.coolingMinutes &&
          other.packMinutes == this.packMinutes &&
          other.qtyPadariaFechados == this.qtyPadariaFechados &&
          other.qtyReservaBranco == this.qtyReservaBranco &&
          other.qtyReservaVidro == this.qtyReservaVidro &&
          other.isActive == this.isActive &&
          other.isOutOfStock == this.isOutOfStock &&
          other.updatedAt == this.updatedAt);
}

class ProductsCompanion extends UpdateCompanion<Product> {
  final Value<String> id;
  final Value<String> scaleCode;
  final Value<String> name;
  final Value<String> brand;
  final Value<String> category;
  final Value<String> subCategory;
  final Value<String?> postOpenCode;
  final Value<int> postOpenValidityDays;
  final Value<int> shelfLifeHours;
  final Value<int> unitsPerPack;
  final Value<String> packagingType;
  final Value<double> packagingFraction;
  final Value<String?> barcode;
  final Value<int?> bagWeightGrams;
  final Value<String?> bakingGroup;
  final Value<int> thawMinutes;
  final Value<int> bakeMinutes;
  final Value<int> bakeTempC;
  final Value<int> steamCount;
  final Value<int> coolingMinutes;
  final Value<int> packMinutes;
  final Value<int> qtyPadariaFechados;
  final Value<int> qtyReservaBranco;
  final Value<int> qtyReservaVidro;
  final Value<bool> isActive;
  final Value<bool> isOutOfStock;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ProductsCompanion({
    this.id = const Value.absent(),
    this.scaleCode = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.category = const Value.absent(),
    this.subCategory = const Value.absent(),
    this.postOpenCode = const Value.absent(),
    this.postOpenValidityDays = const Value.absent(),
    this.shelfLifeHours = const Value.absent(),
    this.unitsPerPack = const Value.absent(),
    this.packagingType = const Value.absent(),
    this.packagingFraction = const Value.absent(),
    this.barcode = const Value.absent(),
    this.bagWeightGrams = const Value.absent(),
    this.bakingGroup = const Value.absent(),
    this.thawMinutes = const Value.absent(),
    this.bakeMinutes = const Value.absent(),
    this.bakeTempC = const Value.absent(),
    this.steamCount = const Value.absent(),
    this.coolingMinutes = const Value.absent(),
    this.packMinutes = const Value.absent(),
    this.qtyPadariaFechados = const Value.absent(),
    this.qtyReservaBranco = const Value.absent(),
    this.qtyReservaVidro = const Value.absent(),
    this.isActive = const Value.absent(),
    this.isOutOfStock = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductsCompanion.insert({
    required String id,
    required String scaleCode,
    required String name,
    required String brand,
    required String category,
    this.subCategory = const Value.absent(),
    this.postOpenCode = const Value.absent(),
    this.postOpenValidityDays = const Value.absent(),
    this.shelfLifeHours = const Value.absent(),
    this.unitsPerPack = const Value.absent(),
    required String packagingType,
    this.packagingFraction = const Value.absent(),
    this.barcode = const Value.absent(),
    this.bagWeightGrams = const Value.absent(),
    this.bakingGroup = const Value.absent(),
    this.thawMinutes = const Value.absent(),
    this.bakeMinutes = const Value.absent(),
    this.bakeTempC = const Value.absent(),
    this.steamCount = const Value.absent(),
    this.coolingMinutes = const Value.absent(),
    this.packMinutes = const Value.absent(),
    this.qtyPadariaFechados = const Value.absent(),
    this.qtyReservaBranco = const Value.absent(),
    this.qtyReservaVidro = const Value.absent(),
    this.isActive = const Value.absent(),
    this.isOutOfStock = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       scaleCode = Value(scaleCode),
       name = Value(name),
       brand = Value(brand),
       category = Value(category),
       packagingType = Value(packagingType);
  static Insertable<Product> custom({
    Expression<String>? id,
    Expression<String>? scaleCode,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<String>? category,
    Expression<String>? subCategory,
    Expression<String>? postOpenCode,
    Expression<int>? postOpenValidityDays,
    Expression<int>? shelfLifeHours,
    Expression<int>? unitsPerPack,
    Expression<String>? packagingType,
    Expression<double>? packagingFraction,
    Expression<String>? barcode,
    Expression<int>? bagWeightGrams,
    Expression<String>? bakingGroup,
    Expression<int>? thawMinutes,
    Expression<int>? bakeMinutes,
    Expression<int>? bakeTempC,
    Expression<int>? steamCount,
    Expression<int>? coolingMinutes,
    Expression<int>? packMinutes,
    Expression<int>? qtyPadariaFechados,
    Expression<int>? qtyReservaBranco,
    Expression<int>? qtyReservaVidro,
    Expression<bool>? isActive,
    Expression<bool>? isOutOfStock,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scaleCode != null) 'scale_code': scaleCode,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (category != null) 'category': category,
      if (subCategory != null) 'sub_category': subCategory,
      if (postOpenCode != null) 'post_open_code': postOpenCode,
      if (postOpenValidityDays != null)
        'post_open_validity_days': postOpenValidityDays,
      if (shelfLifeHours != null) 'shelf_life_hours': shelfLifeHours,
      if (unitsPerPack != null) 'units_per_pack': unitsPerPack,
      if (packagingType != null) 'packaging_type': packagingType,
      if (packagingFraction != null) 'packaging_fraction': packagingFraction,
      if (barcode != null) 'barcode': barcode,
      if (bagWeightGrams != null) 'bag_weight_grams': bagWeightGrams,
      if (bakingGroup != null) 'baking_group': bakingGroup,
      if (thawMinutes != null) 'thaw_minutes': thawMinutes,
      if (bakeMinutes != null) 'bake_minutes': bakeMinutes,
      if (bakeTempC != null) 'bake_temp_c': bakeTempC,
      if (steamCount != null) 'steam_count': steamCount,
      if (coolingMinutes != null) 'cooling_minutes': coolingMinutes,
      if (packMinutes != null) 'pack_minutes': packMinutes,
      if (qtyPadariaFechados != null)
        'qty_padaria_fechados': qtyPadariaFechados,
      if (qtyReservaBranco != null) 'qty_reserva_branco': qtyReservaBranco,
      if (qtyReservaVidro != null) 'qty_reserva_vidro': qtyReservaVidro,
      if (isActive != null) 'is_active': isActive,
      if (isOutOfStock != null) 'is_out_of_stock': isOutOfStock,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductsCompanion copyWith({
    Value<String>? id,
    Value<String>? scaleCode,
    Value<String>? name,
    Value<String>? brand,
    Value<String>? category,
    Value<String>? subCategory,
    Value<String?>? postOpenCode,
    Value<int>? postOpenValidityDays,
    Value<int>? shelfLifeHours,
    Value<int>? unitsPerPack,
    Value<String>? packagingType,
    Value<double>? packagingFraction,
    Value<String?>? barcode,
    Value<int?>? bagWeightGrams,
    Value<String?>? bakingGroup,
    Value<int>? thawMinutes,
    Value<int>? bakeMinutes,
    Value<int>? bakeTempC,
    Value<int>? steamCount,
    Value<int>? coolingMinutes,
    Value<int>? packMinutes,
    Value<int>? qtyPadariaFechados,
    Value<int>? qtyReservaBranco,
    Value<int>? qtyReservaVidro,
    Value<bool>? isActive,
    Value<bool>? isOutOfStock,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ProductsCompanion(
      id: id ?? this.id,
      scaleCode: scaleCode ?? this.scaleCode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      subCategory: subCategory ?? this.subCategory,
      postOpenCode: postOpenCode ?? this.postOpenCode,
      postOpenValidityDays: postOpenValidityDays ?? this.postOpenValidityDays,
      shelfLifeHours: shelfLifeHours ?? this.shelfLifeHours,
      unitsPerPack: unitsPerPack ?? this.unitsPerPack,
      packagingType: packagingType ?? this.packagingType,
      packagingFraction: packagingFraction ?? this.packagingFraction,
      barcode: barcode ?? this.barcode,
      bagWeightGrams: bagWeightGrams ?? this.bagWeightGrams,
      bakingGroup: bakingGroup ?? this.bakingGroup,
      thawMinutes: thawMinutes ?? this.thawMinutes,
      bakeMinutes: bakeMinutes ?? this.bakeMinutes,
      bakeTempC: bakeTempC ?? this.bakeTempC,
      steamCount: steamCount ?? this.steamCount,
      coolingMinutes: coolingMinutes ?? this.coolingMinutes,
      packMinutes: packMinutes ?? this.packMinutes,
      qtyPadariaFechados: qtyPadariaFechados ?? this.qtyPadariaFechados,
      qtyReservaBranco: qtyReservaBranco ?? this.qtyReservaBranco,
      qtyReservaVidro: qtyReservaVidro ?? this.qtyReservaVidro,
      isActive: isActive ?? this.isActive,
      isOutOfStock: isOutOfStock ?? this.isOutOfStock,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (scaleCode.present) {
      map['scale_code'] = Variable<String>(scaleCode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (subCategory.present) {
      map['sub_category'] = Variable<String>(subCategory.value);
    }
    if (postOpenCode.present) {
      map['post_open_code'] = Variable<String>(postOpenCode.value);
    }
    if (postOpenValidityDays.present) {
      map['post_open_validity_days'] = Variable<int>(
        postOpenValidityDays.value,
      );
    }
    if (shelfLifeHours.present) {
      map['shelf_life_hours'] = Variable<int>(shelfLifeHours.value);
    }
    if (unitsPerPack.present) {
      map['units_per_pack'] = Variable<int>(unitsPerPack.value);
    }
    if (packagingType.present) {
      map['packaging_type'] = Variable<String>(packagingType.value);
    }
    if (packagingFraction.present) {
      map['packaging_fraction'] = Variable<double>(packagingFraction.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (bagWeightGrams.present) {
      map['bag_weight_grams'] = Variable<int>(bagWeightGrams.value);
    }
    if (bakingGroup.present) {
      map['baking_group'] = Variable<String>(bakingGroup.value);
    }
    if (thawMinutes.present) {
      map['thaw_minutes'] = Variable<int>(thawMinutes.value);
    }
    if (bakeMinutes.present) {
      map['bake_minutes'] = Variable<int>(bakeMinutes.value);
    }
    if (bakeTempC.present) {
      map['bake_temp_c'] = Variable<int>(bakeTempC.value);
    }
    if (steamCount.present) {
      map['steam_count'] = Variable<int>(steamCount.value);
    }
    if (coolingMinutes.present) {
      map['cooling_minutes'] = Variable<int>(coolingMinutes.value);
    }
    if (packMinutes.present) {
      map['pack_minutes'] = Variable<int>(packMinutes.value);
    }
    if (qtyPadariaFechados.present) {
      map['qty_padaria_fechados'] = Variable<int>(qtyPadariaFechados.value);
    }
    if (qtyReservaBranco.present) {
      map['qty_reserva_branco'] = Variable<int>(qtyReservaBranco.value);
    }
    if (qtyReservaVidro.present) {
      map['qty_reserva_vidro'] = Variable<int>(qtyReservaVidro.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (isOutOfStock.present) {
      map['is_out_of_stock'] = Variable<bool>(isOutOfStock.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductsCompanion(')
          ..write('id: $id, ')
          ..write('scaleCode: $scaleCode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('category: $category, ')
          ..write('subCategory: $subCategory, ')
          ..write('postOpenCode: $postOpenCode, ')
          ..write('postOpenValidityDays: $postOpenValidityDays, ')
          ..write('shelfLifeHours: $shelfLifeHours, ')
          ..write('unitsPerPack: $unitsPerPack, ')
          ..write('packagingType: $packagingType, ')
          ..write('packagingFraction: $packagingFraction, ')
          ..write('barcode: $barcode, ')
          ..write('bagWeightGrams: $bagWeightGrams, ')
          ..write('bakingGroup: $bakingGroup, ')
          ..write('thawMinutes: $thawMinutes, ')
          ..write('bakeMinutes: $bakeMinutes, ')
          ..write('bakeTempC: $bakeTempC, ')
          ..write('steamCount: $steamCount, ')
          ..write('coolingMinutes: $coolingMinutes, ')
          ..write('packMinutes: $packMinutes, ')
          ..write('qtyPadariaFechados: $qtyPadariaFechados, ')
          ..write('qtyReservaBranco: $qtyReservaBranco, ')
          ..write('qtyReservaVidro: $qtyReservaVidro, ')
          ..write('isActive: $isActive, ')
          ..write('isOutOfStock: $isOutOfStock, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CdReceiptsTable extends CdReceipts
    with TableInfo<$CdReceiptsTable, CdReceipt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CdReceiptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _receivedDateMeta = const VerificationMeta(
    'receivedDate',
  );
  @override
  late final GeneratedColumn<String> receivedDate = GeneratedColumn<String>(
    'received_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiryDateMeta = const VerificationMeta(
    'expiryDate',
  );
  @override
  late final GeneratedColumn<String> expiryDate = GeneratedColumn<String>(
    'expiry_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _destinationFreezerMeta =
      const VerificationMeta('destinationFreezer');
  @override
  late final GeneratedColumn<String> destinationFreezer =
      GeneratedColumn<String>(
        'destination_freezer',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('branco'),
      );
  static const VerificationMeta _sealedPacksQtyMeta = const VerificationMeta(
    'sealedPacksQty',
  );
  @override
  late final GeneratedColumn<int> sealedPacksQty = GeneratedColumn<int>(
    'sealed_packs_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remainingSealedQtyMeta =
      const VerificationMeta('remainingSealedQty');
  @override
  late final GeneratedColumn<int> remainingSealedQty = GeneratedColumn<int>(
    'remaining_sealed_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _batchNoteMeta = const VerificationMeta(
    'batchNote',
  );
  @override
  late final GeneratedColumn<String> batchNote = GeneratedColumn<String>(
    'batch_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    receivedDate,
    expiryDate,
    destinationFreezer,
    sealedPacksQty,
    remainingSealedQty,
    batchNote,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cd_receipts';
  @override
  VerificationContext validateIntegrity(
    Insertable<CdReceipt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('received_date')) {
      context.handle(
        _receivedDateMeta,
        receivedDate.isAcceptableOrUnknown(
          data['received_date']!,
          _receivedDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_receivedDateMeta);
    }
    if (data.containsKey('expiry_date')) {
      context.handle(
        _expiryDateMeta,
        expiryDate.isAcceptableOrUnknown(data['expiry_date']!, _expiryDateMeta),
      );
    }
    if (data.containsKey('destination_freezer')) {
      context.handle(
        _destinationFreezerMeta,
        destinationFreezer.isAcceptableOrUnknown(
          data['destination_freezer']!,
          _destinationFreezerMeta,
        ),
      );
    }
    if (data.containsKey('sealed_packs_qty')) {
      context.handle(
        _sealedPacksQtyMeta,
        sealedPacksQty.isAcceptableOrUnknown(
          data['sealed_packs_qty']!,
          _sealedPacksQtyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sealedPacksQtyMeta);
    }
    if (data.containsKey('remaining_sealed_qty')) {
      context.handle(
        _remainingSealedQtyMeta,
        remainingSealedQty.isAcceptableOrUnknown(
          data['remaining_sealed_qty']!,
          _remainingSealedQtyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_remainingSealedQtyMeta);
    }
    if (data.containsKey('batch_note')) {
      context.handle(
        _batchNoteMeta,
        batchNote.isAcceptableOrUnknown(data['batch_note']!, _batchNoteMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CdReceipt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CdReceipt(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      receivedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}received_date'],
      )!,
      expiryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_date'],
      ),
      destinationFreezer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}destination_freezer'],
      )!,
      sealedPacksQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sealed_packs_qty'],
      )!,
      remainingSealedQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remaining_sealed_qty'],
      )!,
      batchNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_note'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CdReceiptsTable createAlias(String alias) {
    return $CdReceiptsTable(attachedDatabase, alias);
  }
}

class CdReceipt extends DataClass implements Insertable<CdReceipt> {
  final String id;
  final String productId;
  final String receivedDate;
  final String? expiryDate;
  final String destinationFreezer;
  final int sealedPacksQty;
  final int remainingSealedQty;
  final String? batchNote;
  final DateTime updatedAt;
  const CdReceipt({
    required this.id,
    required this.productId,
    required this.receivedDate,
    this.expiryDate,
    required this.destinationFreezer,
    required this.sealedPacksQty,
    required this.remainingSealedQty,
    this.batchNote,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['received_date'] = Variable<String>(receivedDate);
    if (!nullToAbsent || expiryDate != null) {
      map['expiry_date'] = Variable<String>(expiryDate);
    }
    map['destination_freezer'] = Variable<String>(destinationFreezer);
    map['sealed_packs_qty'] = Variable<int>(sealedPacksQty);
    map['remaining_sealed_qty'] = Variable<int>(remainingSealedQty);
    if (!nullToAbsent || batchNote != null) {
      map['batch_note'] = Variable<String>(batchNote);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CdReceiptsCompanion toCompanion(bool nullToAbsent) {
    return CdReceiptsCompanion(
      id: Value(id),
      productId: Value(productId),
      receivedDate: Value(receivedDate),
      expiryDate: expiryDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryDate),
      destinationFreezer: Value(destinationFreezer),
      sealedPacksQty: Value(sealedPacksQty),
      remainingSealedQty: Value(remainingSealedQty),
      batchNote: batchNote == null && nullToAbsent
          ? const Value.absent()
          : Value(batchNote),
      updatedAt: Value(updatedAt),
    );
  }

  factory CdReceipt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CdReceipt(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      receivedDate: serializer.fromJson<String>(json['receivedDate']),
      expiryDate: serializer.fromJson<String?>(json['expiryDate']),
      destinationFreezer: serializer.fromJson<String>(
        json['destinationFreezer'],
      ),
      sealedPacksQty: serializer.fromJson<int>(json['sealedPacksQty']),
      remainingSealedQty: serializer.fromJson<int>(json['remainingSealedQty']),
      batchNote: serializer.fromJson<String?>(json['batchNote']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'receivedDate': serializer.toJson<String>(receivedDate),
      'expiryDate': serializer.toJson<String?>(expiryDate),
      'destinationFreezer': serializer.toJson<String>(destinationFreezer),
      'sealedPacksQty': serializer.toJson<int>(sealedPacksQty),
      'remainingSealedQty': serializer.toJson<int>(remainingSealedQty),
      'batchNote': serializer.toJson<String?>(batchNote),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CdReceipt copyWith({
    String? id,
    String? productId,
    String? receivedDate,
    Value<String?> expiryDate = const Value.absent(),
    String? destinationFreezer,
    int? sealedPacksQty,
    int? remainingSealedQty,
    Value<String?> batchNote = const Value.absent(),
    DateTime? updatedAt,
  }) => CdReceipt(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    receivedDate: receivedDate ?? this.receivedDate,
    expiryDate: expiryDate.present ? expiryDate.value : this.expiryDate,
    destinationFreezer: destinationFreezer ?? this.destinationFreezer,
    sealedPacksQty: sealedPacksQty ?? this.sealedPacksQty,
    remainingSealedQty: remainingSealedQty ?? this.remainingSealedQty,
    batchNote: batchNote.present ? batchNote.value : this.batchNote,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CdReceipt copyWithCompanion(CdReceiptsCompanion data) {
    return CdReceipt(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      receivedDate: data.receivedDate.present
          ? data.receivedDate.value
          : this.receivedDate,
      expiryDate: data.expiryDate.present
          ? data.expiryDate.value
          : this.expiryDate,
      destinationFreezer: data.destinationFreezer.present
          ? data.destinationFreezer.value
          : this.destinationFreezer,
      sealedPacksQty: data.sealedPacksQty.present
          ? data.sealedPacksQty.value
          : this.sealedPacksQty,
      remainingSealedQty: data.remainingSealedQty.present
          ? data.remainingSealedQty.value
          : this.remainingSealedQty,
      batchNote: data.batchNote.present ? data.batchNote.value : this.batchNote,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CdReceipt(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('receivedDate: $receivedDate, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('destinationFreezer: $destinationFreezer, ')
          ..write('sealedPacksQty: $sealedPacksQty, ')
          ..write('remainingSealedQty: $remainingSealedQty, ')
          ..write('batchNote: $batchNote, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    receivedDate,
    expiryDate,
    destinationFreezer,
    sealedPacksQty,
    remainingSealedQty,
    batchNote,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CdReceipt &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.receivedDate == this.receivedDate &&
          other.expiryDate == this.expiryDate &&
          other.destinationFreezer == this.destinationFreezer &&
          other.sealedPacksQty == this.sealedPacksQty &&
          other.remainingSealedQty == this.remainingSealedQty &&
          other.batchNote == this.batchNote &&
          other.updatedAt == this.updatedAt);
}

class CdReceiptsCompanion extends UpdateCompanion<CdReceipt> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String> receivedDate;
  final Value<String?> expiryDate;
  final Value<String> destinationFreezer;
  final Value<int> sealedPacksQty;
  final Value<int> remainingSealedQty;
  final Value<String?> batchNote;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CdReceiptsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.receivedDate = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.destinationFreezer = const Value.absent(),
    this.sealedPacksQty = const Value.absent(),
    this.remainingSealedQty = const Value.absent(),
    this.batchNote = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CdReceiptsCompanion.insert({
    required String id,
    required String productId,
    required String receivedDate,
    this.expiryDate = const Value.absent(),
    this.destinationFreezer = const Value.absent(),
    required int sealedPacksQty,
    required int remainingSealedQty,
    this.batchNote = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       receivedDate = Value(receivedDate),
       sealedPacksQty = Value(sealedPacksQty),
       remainingSealedQty = Value(remainingSealedQty);
  static Insertable<CdReceipt> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? receivedDate,
    Expression<String>? expiryDate,
    Expression<String>? destinationFreezer,
    Expression<int>? sealedPacksQty,
    Expression<int>? remainingSealedQty,
    Expression<String>? batchNote,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (receivedDate != null) 'received_date': receivedDate,
      if (expiryDate != null) 'expiry_date': expiryDate,
      if (destinationFreezer != null) 'destination_freezer': destinationFreezer,
      if (sealedPacksQty != null) 'sealed_packs_qty': sealedPacksQty,
      if (remainingSealedQty != null)
        'remaining_sealed_qty': remainingSealedQty,
      if (batchNote != null) 'batch_note': batchNote,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CdReceiptsCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String>? receivedDate,
    Value<String?>? expiryDate,
    Value<String>? destinationFreezer,
    Value<int>? sealedPacksQty,
    Value<int>? remainingSealedQty,
    Value<String?>? batchNote,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CdReceiptsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      receivedDate: receivedDate ?? this.receivedDate,
      expiryDate: expiryDate ?? this.expiryDate,
      destinationFreezer: destinationFreezer ?? this.destinationFreezer,
      sealedPacksQty: sealedPacksQty ?? this.sealedPacksQty,
      remainingSealedQty: remainingSealedQty ?? this.remainingSealedQty,
      batchNote: batchNote ?? this.batchNote,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (receivedDate.present) {
      map['received_date'] = Variable<String>(receivedDate.value);
    }
    if (expiryDate.present) {
      map['expiry_date'] = Variable<String>(expiryDate.value);
    }
    if (destinationFreezer.present) {
      map['destination_freezer'] = Variable<String>(destinationFreezer.value);
    }
    if (sealedPacksQty.present) {
      map['sealed_packs_qty'] = Variable<int>(sealedPacksQty.value);
    }
    if (remainingSealedQty.present) {
      map['remaining_sealed_qty'] = Variable<int>(remainingSealedQty.value);
    }
    if (batchNote.present) {
      map['batch_note'] = Variable<String>(batchNote.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CdReceiptsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('receivedDate: $receivedDate, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('destinationFreezer: $destinationFreezer, ')
          ..write('sealedPacksQty: $sealedPacksQty, ')
          ..write('remainingSealedQty: $remainingSealedQty, ')
          ..write('batchNote: $batchNote, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OpenPackagesTable extends OpenPackages
    with TableInfo<$OpenPackagesTable, OpenPackage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OpenPackagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta(
    'openedAt',
  );
  @override
  late final GeneratedColumn<DateTime> openedAt = GeneratedColumn<DateTime>(
    'opened_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cdReceiptIdMeta = const VerificationMeta(
    'cdReceiptId',
  );
  @override
  late final GeneratedColumn<String> cdReceiptId = GeneratedColumn<String>(
    'cd_receipt_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cdReceivedDateMeta = const VerificationMeta(
    'cdReceivedDate',
  );
  @override
  late final GeneratedColumn<String> cdReceivedDate = GeneratedColumn<String>(
    'cd_received_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isFinishedMeta = const VerificationMeta(
    'isFinished',
  );
  @override
  late final GeneratedColumn<bool> isFinished = GeneratedColumn<bool>(
    'is_finished',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_finished" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    openedAt,
    expiresAt,
    cdReceiptId,
    cdReceivedDate,
    isFinished,
    finishedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'open_packages';
  @override
  VerificationContext validateIntegrity(
    Insertable<OpenPackage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('opened_at')) {
      context.handle(
        _openedAtMeta,
        openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_openedAtMeta);
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    } else if (isInserting) {
      context.missing(_expiresAtMeta);
    }
    if (data.containsKey('cd_receipt_id')) {
      context.handle(
        _cdReceiptIdMeta,
        cdReceiptId.isAcceptableOrUnknown(
          data['cd_receipt_id']!,
          _cdReceiptIdMeta,
        ),
      );
    }
    if (data.containsKey('cd_received_date')) {
      context.handle(
        _cdReceivedDateMeta,
        cdReceivedDate.isAcceptableOrUnknown(
          data['cd_received_date']!,
          _cdReceivedDateMeta,
        ),
      );
    }
    if (data.containsKey('is_finished')) {
      context.handle(
        _isFinishedMeta,
        isFinished.isAcceptableOrUnknown(data['is_finished']!, _isFinishedMeta),
      );
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OpenPackage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OpenPackage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      openedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}opened_at'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      )!,
      cdReceiptId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cd_receipt_id'],
      ),
      cdReceivedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cd_received_date'],
      ),
      isFinished: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_finished'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $OpenPackagesTable createAlias(String alias) {
    return $OpenPackagesTable(attachedDatabase, alias);
  }
}

class OpenPackage extends DataClass implements Insertable<OpenPackage> {
  final String id;
  final String productId;
  final DateTime openedAt;
  final DateTime expiresAt;
  final String? cdReceiptId;
  final String? cdReceivedDate;
  final bool isFinished;
  final DateTime? finishedAt;
  final DateTime updatedAt;
  const OpenPackage({
    required this.id,
    required this.productId,
    required this.openedAt,
    required this.expiresAt,
    this.cdReceiptId,
    this.cdReceivedDate,
    required this.isFinished,
    this.finishedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['opened_at'] = Variable<DateTime>(openedAt);
    map['expires_at'] = Variable<DateTime>(expiresAt);
    if (!nullToAbsent || cdReceiptId != null) {
      map['cd_receipt_id'] = Variable<String>(cdReceiptId);
    }
    if (!nullToAbsent || cdReceivedDate != null) {
      map['cd_received_date'] = Variable<String>(cdReceivedDate);
    }
    map['is_finished'] = Variable<bool>(isFinished);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  OpenPackagesCompanion toCompanion(bool nullToAbsent) {
    return OpenPackagesCompanion(
      id: Value(id),
      productId: Value(productId),
      openedAt: Value(openedAt),
      expiresAt: Value(expiresAt),
      cdReceiptId: cdReceiptId == null && nullToAbsent
          ? const Value.absent()
          : Value(cdReceiptId),
      cdReceivedDate: cdReceivedDate == null && nullToAbsent
          ? const Value.absent()
          : Value(cdReceivedDate),
      isFinished: Value(isFinished),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory OpenPackage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OpenPackage(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      openedAt: serializer.fromJson<DateTime>(json['openedAt']),
      expiresAt: serializer.fromJson<DateTime>(json['expiresAt']),
      cdReceiptId: serializer.fromJson<String?>(json['cdReceiptId']),
      cdReceivedDate: serializer.fromJson<String?>(json['cdReceivedDate']),
      isFinished: serializer.fromJson<bool>(json['isFinished']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'openedAt': serializer.toJson<DateTime>(openedAt),
      'expiresAt': serializer.toJson<DateTime>(expiresAt),
      'cdReceiptId': serializer.toJson<String?>(cdReceiptId),
      'cdReceivedDate': serializer.toJson<String?>(cdReceivedDate),
      'isFinished': serializer.toJson<bool>(isFinished),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  OpenPackage copyWith({
    String? id,
    String? productId,
    DateTime? openedAt,
    DateTime? expiresAt,
    Value<String?> cdReceiptId = const Value.absent(),
    Value<String?> cdReceivedDate = const Value.absent(),
    bool? isFinished,
    Value<DateTime?> finishedAt = const Value.absent(),
    DateTime? updatedAt,
  }) => OpenPackage(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    openedAt: openedAt ?? this.openedAt,
    expiresAt: expiresAt ?? this.expiresAt,
    cdReceiptId: cdReceiptId.present ? cdReceiptId.value : this.cdReceiptId,
    cdReceivedDate: cdReceivedDate.present
        ? cdReceivedDate.value
        : this.cdReceivedDate,
    isFinished: isFinished ?? this.isFinished,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  OpenPackage copyWithCompanion(OpenPackagesCompanion data) {
    return OpenPackage(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      cdReceiptId: data.cdReceiptId.present
          ? data.cdReceiptId.value
          : this.cdReceiptId,
      cdReceivedDate: data.cdReceivedDate.present
          ? data.cdReceivedDate.value
          : this.cdReceivedDate,
      isFinished: data.isFinished.present
          ? data.isFinished.value
          : this.isFinished,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OpenPackage(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('openedAt: $openedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('cdReceiptId: $cdReceiptId, ')
          ..write('cdReceivedDate: $cdReceivedDate, ')
          ..write('isFinished: $isFinished, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    openedAt,
    expiresAt,
    cdReceiptId,
    cdReceivedDate,
    isFinished,
    finishedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OpenPackage &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.openedAt == this.openedAt &&
          other.expiresAt == this.expiresAt &&
          other.cdReceiptId == this.cdReceiptId &&
          other.cdReceivedDate == this.cdReceivedDate &&
          other.isFinished == this.isFinished &&
          other.finishedAt == this.finishedAt &&
          other.updatedAt == this.updatedAt);
}

class OpenPackagesCompanion extends UpdateCompanion<OpenPackage> {
  final Value<String> id;
  final Value<String> productId;
  final Value<DateTime> openedAt;
  final Value<DateTime> expiresAt;
  final Value<String?> cdReceiptId;
  final Value<String?> cdReceivedDate;
  final Value<bool> isFinished;
  final Value<DateTime?> finishedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const OpenPackagesCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.cdReceiptId = const Value.absent(),
    this.cdReceivedDate = const Value.absent(),
    this.isFinished = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OpenPackagesCompanion.insert({
    required String id,
    required String productId,
    required DateTime openedAt,
    required DateTime expiresAt,
    this.cdReceiptId = const Value.absent(),
    this.cdReceivedDate = const Value.absent(),
    this.isFinished = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       openedAt = Value(openedAt),
       expiresAt = Value(expiresAt);
  static Insertable<OpenPackage> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<DateTime>? openedAt,
    Expression<DateTime>? expiresAt,
    Expression<String>? cdReceiptId,
    Expression<String>? cdReceivedDate,
    Expression<bool>? isFinished,
    Expression<DateTime>? finishedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (openedAt != null) 'opened_at': openedAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (cdReceiptId != null) 'cd_receipt_id': cdReceiptId,
      if (cdReceivedDate != null) 'cd_received_date': cdReceivedDate,
      if (isFinished != null) 'is_finished': isFinished,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OpenPackagesCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<DateTime>? openedAt,
    Value<DateTime>? expiresAt,
    Value<String?>? cdReceiptId,
    Value<String?>? cdReceivedDate,
    Value<bool>? isFinished,
    Value<DateTime?>? finishedAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return OpenPackagesCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      openedAt: openedAt ?? this.openedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      cdReceiptId: cdReceiptId ?? this.cdReceiptId,
      cdReceivedDate: cdReceivedDate ?? this.cdReceivedDate,
      isFinished: isFinished ?? this.isFinished,
      finishedAt: finishedAt ?? this.finishedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<DateTime>(openedAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (cdReceiptId.present) {
      map['cd_receipt_id'] = Variable<String>(cdReceiptId.value);
    }
    if (cdReceivedDate.present) {
      map['cd_received_date'] = Variable<String>(cdReceivedDate.value);
    }
    if (isFinished.present) {
      map['is_finished'] = Variable<bool>(isFinished.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OpenPackagesCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('openedAt: $openedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('cdReceiptId: $cdReceiptId, ')
          ..write('cdReceivedDate: $cdReceivedDate, ')
          ..write('isFinished: $isFinished, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConsumablesTable extends Consumables
    with TableInfo<$ConsumablesTable, Consumable> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConsumablesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priorityTierMeta = const VerificationMeta(
    'priorityTier',
  );
  @override
  late final GeneratedColumn<int> priorityTier = GeneratedColumn<int>(
    'priority_tier',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _sealedQtyMeta = const VerificationMeta(
    'sealedQty',
  );
  @override
  late final GeneratedColumn<double> sealedQty = GeneratedColumn<double>(
    'sealed_qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _unitLabelMeta = const VerificationMeta(
    'unitLabel',
  );
  @override
  late final GeneratedColumn<String> unitLabel = GeneratedColumn<String>(
    'unit_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unid'),
  );
  static const VerificationMeta _postOpenCodeMeta = const VerificationMeta(
    'postOpenCode',
  );
  @override
  late final GeneratedColumn<String> postOpenCode = GeneratedColumn<String>(
    'post_open_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _postOpenValidityDaysMeta =
      const VerificationMeta('postOpenValidityDays');
  @override
  late final GeneratedColumn<int> postOpenValidityDays = GeneratedColumn<int>(
    'post_open_validity_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    category,
    priorityTier,
    sealedQty,
    unitLabel,
    postOpenCode,
    postOpenValidityDays,
    barcode,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'consumables';
  @override
  VerificationContext validateIntegrity(
    Insertable<Consumable> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('priority_tier')) {
      context.handle(
        _priorityTierMeta,
        priorityTier.isAcceptableOrUnknown(
          data['priority_tier']!,
          _priorityTierMeta,
        ),
      );
    }
    if (data.containsKey('sealed_qty')) {
      context.handle(
        _sealedQtyMeta,
        sealedQty.isAcceptableOrUnknown(data['sealed_qty']!, _sealedQtyMeta),
      );
    }
    if (data.containsKey('unit_label')) {
      context.handle(
        _unitLabelMeta,
        unitLabel.isAcceptableOrUnknown(data['unit_label']!, _unitLabelMeta),
      );
    }
    if (data.containsKey('post_open_code')) {
      context.handle(
        _postOpenCodeMeta,
        postOpenCode.isAcceptableOrUnknown(
          data['post_open_code']!,
          _postOpenCodeMeta,
        ),
      );
    }
    if (data.containsKey('post_open_validity_days')) {
      context.handle(
        _postOpenValidityDaysMeta,
        postOpenValidityDays.isAcceptableOrUnknown(
          data['post_open_validity_days']!,
          _postOpenValidityDaysMeta,
        ),
      );
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Consumable map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Consumable(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      priorityTier: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority_tier'],
      )!,
      sealedQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sealed_qty'],
      )!,
      unitLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_label'],
      )!,
      postOpenCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}post_open_code'],
      ),
      postOpenValidityDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}post_open_validity_days'],
      ),
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ConsumablesTable createAlias(String alias) {
    return $ConsumablesTable(attachedDatabase, alias);
  }
}

class Consumable extends DataClass implements Insertable<Consumable> {
  final String id;
  final String name;
  final String category;
  final int priorityTier;
  final double sealedQty;
  final String unitLabel;
  final String? postOpenCode;
  final int? postOpenValidityDays;
  final String? barcode;
  final DateTime updatedAt;
  const Consumable({
    required this.id,
    required this.name,
    required this.category,
    required this.priorityTier,
    required this.sealedQty,
    required this.unitLabel,
    this.postOpenCode,
    this.postOpenValidityDays,
    this.barcode,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['priority_tier'] = Variable<int>(priorityTier);
    map['sealed_qty'] = Variable<double>(sealedQty);
    map['unit_label'] = Variable<String>(unitLabel);
    if (!nullToAbsent || postOpenCode != null) {
      map['post_open_code'] = Variable<String>(postOpenCode);
    }
    if (!nullToAbsent || postOpenValidityDays != null) {
      map['post_open_validity_days'] = Variable<int>(postOpenValidityDays);
    }
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ConsumablesCompanion toCompanion(bool nullToAbsent) {
    return ConsumablesCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(category),
      priorityTier: Value(priorityTier),
      sealedQty: Value(sealedQty),
      unitLabel: Value(unitLabel),
      postOpenCode: postOpenCode == null && nullToAbsent
          ? const Value.absent()
          : Value(postOpenCode),
      postOpenValidityDays: postOpenValidityDays == null && nullToAbsent
          ? const Value.absent()
          : Value(postOpenValidityDays),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      updatedAt: Value(updatedAt),
    );
  }

  factory Consumable.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Consumable(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      priorityTier: serializer.fromJson<int>(json['priorityTier']),
      sealedQty: serializer.fromJson<double>(json['sealedQty']),
      unitLabel: serializer.fromJson<String>(json['unitLabel']),
      postOpenCode: serializer.fromJson<String?>(json['postOpenCode']),
      postOpenValidityDays: serializer.fromJson<int?>(
        json['postOpenValidityDays'],
      ),
      barcode: serializer.fromJson<String?>(json['barcode']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'priorityTier': serializer.toJson<int>(priorityTier),
      'sealedQty': serializer.toJson<double>(sealedQty),
      'unitLabel': serializer.toJson<String>(unitLabel),
      'postOpenCode': serializer.toJson<String?>(postOpenCode),
      'postOpenValidityDays': serializer.toJson<int?>(postOpenValidityDays),
      'barcode': serializer.toJson<String?>(barcode),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Consumable copyWith({
    String? id,
    String? name,
    String? category,
    int? priorityTier,
    double? sealedQty,
    String? unitLabel,
    Value<String?> postOpenCode = const Value.absent(),
    Value<int?> postOpenValidityDays = const Value.absent(),
    Value<String?> barcode = const Value.absent(),
    DateTime? updatedAt,
  }) => Consumable(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    priorityTier: priorityTier ?? this.priorityTier,
    sealedQty: sealedQty ?? this.sealedQty,
    unitLabel: unitLabel ?? this.unitLabel,
    postOpenCode: postOpenCode.present ? postOpenCode.value : this.postOpenCode,
    postOpenValidityDays: postOpenValidityDays.present
        ? postOpenValidityDays.value
        : this.postOpenValidityDays,
    barcode: barcode.present ? barcode.value : this.barcode,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Consumable copyWithCompanion(ConsumablesCompanion data) {
    return Consumable(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      priorityTier: data.priorityTier.present
          ? data.priorityTier.value
          : this.priorityTier,
      sealedQty: data.sealedQty.present ? data.sealedQty.value : this.sealedQty,
      unitLabel: data.unitLabel.present ? data.unitLabel.value : this.unitLabel,
      postOpenCode: data.postOpenCode.present
          ? data.postOpenCode.value
          : this.postOpenCode,
      postOpenValidityDays: data.postOpenValidityDays.present
          ? data.postOpenValidityDays.value
          : this.postOpenValidityDays,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Consumable(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('priorityTier: $priorityTier, ')
          ..write('sealedQty: $sealedQty, ')
          ..write('unitLabel: $unitLabel, ')
          ..write('postOpenCode: $postOpenCode, ')
          ..write('postOpenValidityDays: $postOpenValidityDays, ')
          ..write('barcode: $barcode, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    category,
    priorityTier,
    sealedQty,
    unitLabel,
    postOpenCode,
    postOpenValidityDays,
    barcode,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Consumable &&
          other.id == this.id &&
          other.name == this.name &&
          other.category == this.category &&
          other.priorityTier == this.priorityTier &&
          other.sealedQty == this.sealedQty &&
          other.unitLabel == this.unitLabel &&
          other.postOpenCode == this.postOpenCode &&
          other.postOpenValidityDays == this.postOpenValidityDays &&
          other.barcode == this.barcode &&
          other.updatedAt == this.updatedAt);
}

class ConsumablesCompanion extends UpdateCompanion<Consumable> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> category;
  final Value<int> priorityTier;
  final Value<double> sealedQty;
  final Value<String> unitLabel;
  final Value<String?> postOpenCode;
  final Value<int?> postOpenValidityDays;
  final Value<String?> barcode;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ConsumablesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.priorityTier = const Value.absent(),
    this.sealedQty = const Value.absent(),
    this.unitLabel = const Value.absent(),
    this.postOpenCode = const Value.absent(),
    this.postOpenValidityDays = const Value.absent(),
    this.barcode = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConsumablesCompanion.insert({
    required String id,
    required String name,
    required String category,
    this.priorityTier = const Value.absent(),
    this.sealedQty = const Value.absent(),
    this.unitLabel = const Value.absent(),
    this.postOpenCode = const Value.absent(),
    this.postOpenValidityDays = const Value.absent(),
    this.barcode = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       category = Value(category);
  static Insertable<Consumable> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? category,
    Expression<int>? priorityTier,
    Expression<double>? sealedQty,
    Expression<String>? unitLabel,
    Expression<String>? postOpenCode,
    Expression<int>? postOpenValidityDays,
    Expression<String>? barcode,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (priorityTier != null) 'priority_tier': priorityTier,
      if (sealedQty != null) 'sealed_qty': sealedQty,
      if (unitLabel != null) 'unit_label': unitLabel,
      if (postOpenCode != null) 'post_open_code': postOpenCode,
      if (postOpenValidityDays != null)
        'post_open_validity_days': postOpenValidityDays,
      if (barcode != null) 'barcode': barcode,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConsumablesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? category,
    Value<int>? priorityTier,
    Value<double>? sealedQty,
    Value<String>? unitLabel,
    Value<String?>? postOpenCode,
    Value<int?>? postOpenValidityDays,
    Value<String?>? barcode,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ConsumablesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      priorityTier: priorityTier ?? this.priorityTier,
      sealedQty: sealedQty ?? this.sealedQty,
      unitLabel: unitLabel ?? this.unitLabel,
      postOpenCode: postOpenCode ?? this.postOpenCode,
      postOpenValidityDays: postOpenValidityDays ?? this.postOpenValidityDays,
      barcode: barcode ?? this.barcode,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (priorityTier.present) {
      map['priority_tier'] = Variable<int>(priorityTier.value);
    }
    if (sealedQty.present) {
      map['sealed_qty'] = Variable<double>(sealedQty.value);
    }
    if (unitLabel.present) {
      map['unit_label'] = Variable<String>(unitLabel.value);
    }
    if (postOpenCode.present) {
      map['post_open_code'] = Variable<String>(postOpenCode.value);
    }
    if (postOpenValidityDays.present) {
      map['post_open_validity_days'] = Variable<int>(
        postOpenValidityDays.value,
      );
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConsumablesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('priorityTier: $priorityTier, ')
          ..write('sealedQty: $sealedQty, ')
          ..write('unitLabel: $unitLabel, ')
          ..write('postOpenCode: $postOpenCode, ')
          ..write('postOpenValidityDays: $postOpenValidityDays, ')
          ..write('barcode: $barcode, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConsumableOpenLogsTable extends ConsumableOpenLogs
    with TableInfo<$ConsumableOpenLogsTable, ConsumableOpenLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConsumableOpenLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _consumableIdMeta = const VerificationMeta(
    'consumableId',
  );
  @override
  late final GeneratedColumn<String> consumableId = GeneratedColumn<String>(
    'consumable_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES consumables (id)',
    ),
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta(
    'openedAt',
  );
  @override
  late final GeneratedColumn<DateTime> openedAt = GeneratedColumn<DateTime>(
    'opened_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentAmountMeta = const VerificationMeta(
    'contentAmount',
  );
  @override
  late final GeneratedColumn<String> contentAmount = GeneratedColumn<String>(
    'content_amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    consumableId,
    openedAt,
    contentAmount,
    notes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'consumable_open_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConsumableOpenLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('consumable_id')) {
      context.handle(
        _consumableIdMeta,
        consumableId.isAcceptableOrUnknown(
          data['consumable_id']!,
          _consumableIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_consumableIdMeta);
    }
    if (data.containsKey('opened_at')) {
      context.handle(
        _openedAtMeta,
        openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_openedAtMeta);
    }
    if (data.containsKey('content_amount')) {
      context.handle(
        _contentAmountMeta,
        contentAmount.isAcceptableOrUnknown(
          data['content_amount']!,
          _contentAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentAmountMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConsumableOpenLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConsumableOpenLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      consumableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}consumable_id'],
      )!,
      openedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}opened_at'],
      )!,
      contentAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_amount'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ConsumableOpenLogsTable createAlias(String alias) {
    return $ConsumableOpenLogsTable(attachedDatabase, alias);
  }
}

class ConsumableOpenLog extends DataClass
    implements Insertable<ConsumableOpenLog> {
  final String id;
  final String consumableId;
  final DateTime openedAt;
  final String contentAmount;
  final String? notes;
  final DateTime updatedAt;
  const ConsumableOpenLog({
    required this.id,
    required this.consumableId,
    required this.openedAt,
    required this.contentAmount,
    this.notes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['consumable_id'] = Variable<String>(consumableId);
    map['opened_at'] = Variable<DateTime>(openedAt);
    map['content_amount'] = Variable<String>(contentAmount);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ConsumableOpenLogsCompanion toCompanion(bool nullToAbsent) {
    return ConsumableOpenLogsCompanion(
      id: Value(id),
      consumableId: Value(consumableId),
      openedAt: Value(openedAt),
      contentAmount: Value(contentAmount),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      updatedAt: Value(updatedAt),
    );
  }

  factory ConsumableOpenLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConsumableOpenLog(
      id: serializer.fromJson<String>(json['id']),
      consumableId: serializer.fromJson<String>(json['consumableId']),
      openedAt: serializer.fromJson<DateTime>(json['openedAt']),
      contentAmount: serializer.fromJson<String>(json['contentAmount']),
      notes: serializer.fromJson<String?>(json['notes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'consumableId': serializer.toJson<String>(consumableId),
      'openedAt': serializer.toJson<DateTime>(openedAt),
      'contentAmount': serializer.toJson<String>(contentAmount),
      'notes': serializer.toJson<String?>(notes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ConsumableOpenLog copyWith({
    String? id,
    String? consumableId,
    DateTime? openedAt,
    String? contentAmount,
    Value<String?> notes = const Value.absent(),
    DateTime? updatedAt,
  }) => ConsumableOpenLog(
    id: id ?? this.id,
    consumableId: consumableId ?? this.consumableId,
    openedAt: openedAt ?? this.openedAt,
    contentAmount: contentAmount ?? this.contentAmount,
    notes: notes.present ? notes.value : this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ConsumableOpenLog copyWithCompanion(ConsumableOpenLogsCompanion data) {
    return ConsumableOpenLog(
      id: data.id.present ? data.id.value : this.id,
      consumableId: data.consumableId.present
          ? data.consumableId.value
          : this.consumableId,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
      contentAmount: data.contentAmount.present
          ? data.contentAmount.value
          : this.contentAmount,
      notes: data.notes.present ? data.notes.value : this.notes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConsumableOpenLog(')
          ..write('id: $id, ')
          ..write('consumableId: $consumableId, ')
          ..write('openedAt: $openedAt, ')
          ..write('contentAmount: $contentAmount, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, consumableId, openedAt, contentAmount, notes, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConsumableOpenLog &&
          other.id == this.id &&
          other.consumableId == this.consumableId &&
          other.openedAt == this.openedAt &&
          other.contentAmount == this.contentAmount &&
          other.notes == this.notes &&
          other.updatedAt == this.updatedAt);
}

class ConsumableOpenLogsCompanion extends UpdateCompanion<ConsumableOpenLog> {
  final Value<String> id;
  final Value<String> consumableId;
  final Value<DateTime> openedAt;
  final Value<String> contentAmount;
  final Value<String?> notes;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ConsumableOpenLogsCompanion({
    this.id = const Value.absent(),
    this.consumableId = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.contentAmount = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConsumableOpenLogsCompanion.insert({
    required String id,
    required String consumableId,
    required DateTime openedAt,
    required String contentAmount,
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       consumableId = Value(consumableId),
       openedAt = Value(openedAt),
       contentAmount = Value(contentAmount);
  static Insertable<ConsumableOpenLog> custom({
    Expression<String>? id,
    Expression<String>? consumableId,
    Expression<DateTime>? openedAt,
    Expression<String>? contentAmount,
    Expression<String>? notes,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (consumableId != null) 'consumable_id': consumableId,
      if (openedAt != null) 'opened_at': openedAt,
      if (contentAmount != null) 'content_amount': contentAmount,
      if (notes != null) 'notes': notes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConsumableOpenLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? consumableId,
    Value<DateTime>? openedAt,
    Value<String>? contentAmount,
    Value<String?>? notes,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ConsumableOpenLogsCompanion(
      id: id ?? this.id,
      consumableId: consumableId ?? this.consumableId,
      openedAt: openedAt ?? this.openedAt,
      contentAmount: contentAmount ?? this.contentAmount,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (consumableId.present) {
      map['consumable_id'] = Variable<String>(consumableId.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<DateTime>(openedAt.value);
    }
    if (contentAmount.present) {
      map['content_amount'] = Variable<String>(contentAmount.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConsumableOpenLogsCompanion(')
          ..write('id: $id, ')
          ..write('consumableId: $consumableId, ')
          ..write('openedAt: $openedAt, ')
          ..write('contentAmount: $contentAmount, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BakingSessionsTable extends BakingSessions
    with TableInfo<$BakingSessionsTable, BakingSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BakingSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionDateMeta = const VerificationMeta(
    'sessionDate',
  );
  @override
  late final GeneratedColumn<String> sessionDate = GeneratedColumn<String>(
    'session_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionNumberMeta = const VerificationMeta(
    'sessionNumber',
  );
  @override
  late final GeneratedColumn<int> sessionNumber = GeneratedColumn<int>(
    'session_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionDate,
    startedAt,
    sessionNumber,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'baking_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<BakingSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_date')) {
      context.handle(
        _sessionDateMeta,
        sessionDate.isAcceptableOrUnknown(
          data['session_date']!,
          _sessionDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionDateMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('session_number')) {
      context.handle(
        _sessionNumberMeta,
        sessionNumber.isAcceptableOrUnknown(
          data['session_number']!,
          _sessionNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionNumberMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BakingSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BakingSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_date'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      sessionNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_number'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BakingSessionsTable createAlias(String alias) {
    return $BakingSessionsTable(attachedDatabase, alias);
  }
}

class BakingSession extends DataClass implements Insertable<BakingSession> {
  final String id;
  final String sessionDate;
  final DateTime startedAt;
  final int sessionNumber;
  final DateTime updatedAt;
  const BakingSession({
    required this.id,
    required this.sessionDate,
    required this.startedAt,
    required this.sessionNumber,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_date'] = Variable<String>(sessionDate);
    map['started_at'] = Variable<DateTime>(startedAt);
    map['session_number'] = Variable<int>(sessionNumber);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  BakingSessionsCompanion toCompanion(bool nullToAbsent) {
    return BakingSessionsCompanion(
      id: Value(id),
      sessionDate: Value(sessionDate),
      startedAt: Value(startedAt),
      sessionNumber: Value(sessionNumber),
      updatedAt: Value(updatedAt),
    );
  }

  factory BakingSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BakingSession(
      id: serializer.fromJson<String>(json['id']),
      sessionDate: serializer.fromJson<String>(json['sessionDate']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      sessionNumber: serializer.fromJson<int>(json['sessionNumber']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionDate': serializer.toJson<String>(sessionDate),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'sessionNumber': serializer.toJson<int>(sessionNumber),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  BakingSession copyWith({
    String? id,
    String? sessionDate,
    DateTime? startedAt,
    int? sessionNumber,
    DateTime? updatedAt,
  }) => BakingSession(
    id: id ?? this.id,
    sessionDate: sessionDate ?? this.sessionDate,
    startedAt: startedAt ?? this.startedAt,
    sessionNumber: sessionNumber ?? this.sessionNumber,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BakingSession copyWithCompanion(BakingSessionsCompanion data) {
    return BakingSession(
      id: data.id.present ? data.id.value : this.id,
      sessionDate: data.sessionDate.present
          ? data.sessionDate.value
          : this.sessionDate,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      sessionNumber: data.sessionNumber.present
          ? data.sessionNumber.value
          : this.sessionNumber,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BakingSession(')
          ..write('id: $id, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('startedAt: $startedAt, ')
          ..write('sessionNumber: $sessionNumber, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, sessionDate, startedAt, sessionNumber, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BakingSession &&
          other.id == this.id &&
          other.sessionDate == this.sessionDate &&
          other.startedAt == this.startedAt &&
          other.sessionNumber == this.sessionNumber &&
          other.updatedAt == this.updatedAt);
}

class BakingSessionsCompanion extends UpdateCompanion<BakingSession> {
  final Value<String> id;
  final Value<String> sessionDate;
  final Value<DateTime> startedAt;
  final Value<int> sessionNumber;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const BakingSessionsCompanion({
    this.id = const Value.absent(),
    this.sessionDate = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.sessionNumber = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BakingSessionsCompanion.insert({
    required String id,
    required String sessionDate,
    required DateTime startedAt,
    required int sessionNumber,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionDate = Value(sessionDate),
       startedAt = Value(startedAt),
       sessionNumber = Value(sessionNumber);
  static Insertable<BakingSession> custom({
    Expression<String>? id,
    Expression<String>? sessionDate,
    Expression<DateTime>? startedAt,
    Expression<int>? sessionNumber,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionDate != null) 'session_date': sessionDate,
      if (startedAt != null) 'started_at': startedAt,
      if (sessionNumber != null) 'session_number': sessionNumber,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BakingSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionDate,
    Value<DateTime>? startedAt,
    Value<int>? sessionNumber,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return BakingSessionsCompanion(
      id: id ?? this.id,
      sessionDate: sessionDate ?? this.sessionDate,
      startedAt: startedAt ?? this.startedAt,
      sessionNumber: sessionNumber ?? this.sessionNumber,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionDate.present) {
      map['session_date'] = Variable<String>(sessionDate.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (sessionNumber.present) {
      map['session_number'] = Variable<int>(sessionNumber.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BakingSessionsCompanion(')
          ..write('id: $id, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('startedAt: $startedAt, ')
          ..write('sessionNumber: $sessionNumber, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FornadaEntriesTable extends FornadaEntries
    with TableInfo<$FornadaEntriesTable, FornadaEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FornadaEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES baking_sessions (id)',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _retailPacksQtyMeta = const VerificationMeta(
    'retailPacksQty',
  );
  @override
  late final GeneratedColumn<int> retailPacksQty = GeneratedColumn<int>(
    'retail_packs_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandejasQtyMeta = const VerificationMeta(
    'bandejasQty',
  );
  @override
  late final GeneratedColumn<int> bandejasQty = GeneratedColumn<int>(
    'bandejas_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _unitsPerPackMeta = const VerificationMeta(
    'unitsPerPack',
  );
  @override
  late final GeneratedColumn<int> unitsPerPack = GeneratedColumn<int>(
    'units_per_pack',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _entryDateMeta = const VerificationMeta(
    'entryDate',
  );
  @override
  late final GeneratedColumn<String> entryDate = GeneratedColumn<String>(
    'entry_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isPromoMeta = const VerificationMeta(
    'isPromo',
  );
  @override
  late final GeneratedColumn<bool> isPromo = GeneratedColumn<bool>(
    'is_promo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_promo" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _promoTypeMeta = const VerificationMeta(
    'promoType',
  );
  @override
  late final GeneratedColumn<String> promoType = GeneratedColumn<String>(
    'promo_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('normal'),
  );
  static const VerificationMeta _shiftTagMeta = const VerificationMeta(
    'shiftTag',
  );
  @override
  late final GeneratedColumn<String> shiftTag = GeneratedColumn<String>(
    'shift_tag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manha'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    productId,
    retailPacksQty,
    bandejasQty,
    unitsPerPack,
    entryDate,
    isPromo,
    promoType,
    shiftTag,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fornada_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<FornadaEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('retail_packs_qty')) {
      context.handle(
        _retailPacksQtyMeta,
        retailPacksQty.isAcceptableOrUnknown(
          data['retail_packs_qty']!,
          _retailPacksQtyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_retailPacksQtyMeta);
    }
    if (data.containsKey('bandejas_qty')) {
      context.handle(
        _bandejasQtyMeta,
        bandejasQty.isAcceptableOrUnknown(
          data['bandejas_qty']!,
          _bandejasQtyMeta,
        ),
      );
    }
    if (data.containsKey('units_per_pack')) {
      context.handle(
        _unitsPerPackMeta,
        unitsPerPack.isAcceptableOrUnknown(
          data['units_per_pack']!,
          _unitsPerPackMeta,
        ),
      );
    }
    if (data.containsKey('entry_date')) {
      context.handle(
        _entryDateMeta,
        entryDate.isAcceptableOrUnknown(data['entry_date']!, _entryDateMeta),
      );
    } else if (isInserting) {
      context.missing(_entryDateMeta);
    }
    if (data.containsKey('is_promo')) {
      context.handle(
        _isPromoMeta,
        isPromo.isAcceptableOrUnknown(data['is_promo']!, _isPromoMeta),
      );
    }
    if (data.containsKey('promo_type')) {
      context.handle(
        _promoTypeMeta,
        promoType.isAcceptableOrUnknown(data['promo_type']!, _promoTypeMeta),
      );
    }
    if (data.containsKey('shift_tag')) {
      context.handle(
        _shiftTagMeta,
        shiftTag.isAcceptableOrUnknown(data['shift_tag']!, _shiftTagMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FornadaEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FornadaEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      retailPacksQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retail_packs_qty'],
      )!,
      bandejasQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bandejas_qty'],
      )!,
      unitsPerPack: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}units_per_pack'],
      ),
      entryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_date'],
      )!,
      isPromo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_promo'],
      )!,
      promoType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promo_type'],
      )!,
      shiftTag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shift_tag'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FornadaEntriesTable createAlias(String alias) {
    return $FornadaEntriesTable(attachedDatabase, alias);
  }
}

class FornadaEntry extends DataClass implements Insertable<FornadaEntry> {
  final String id;
  final String sessionId;
  final String productId;
  final int retailPacksQty;
  final int bandejasQty;
  final int? unitsPerPack;
  final String entryDate;
  final bool isPromo;
  final String promoType;
  final String shiftTag;
  final DateTime createdAt;
  final DateTime updatedAt;
  const FornadaEntry({
    required this.id,
    required this.sessionId,
    required this.productId,
    required this.retailPacksQty,
    required this.bandejasQty,
    this.unitsPerPack,
    required this.entryDate,
    required this.isPromo,
    required this.promoType,
    required this.shiftTag,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['product_id'] = Variable<String>(productId);
    map['retail_packs_qty'] = Variable<int>(retailPacksQty);
    map['bandejas_qty'] = Variable<int>(bandejasQty);
    if (!nullToAbsent || unitsPerPack != null) {
      map['units_per_pack'] = Variable<int>(unitsPerPack);
    }
    map['entry_date'] = Variable<String>(entryDate);
    map['is_promo'] = Variable<bool>(isPromo);
    map['promo_type'] = Variable<String>(promoType);
    map['shift_tag'] = Variable<String>(shiftTag);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FornadaEntriesCompanion toCompanion(bool nullToAbsent) {
    return FornadaEntriesCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      productId: Value(productId),
      retailPacksQty: Value(retailPacksQty),
      bandejasQty: Value(bandejasQty),
      unitsPerPack: unitsPerPack == null && nullToAbsent
          ? const Value.absent()
          : Value(unitsPerPack),
      entryDate: Value(entryDate),
      isPromo: Value(isPromo),
      promoType: Value(promoType),
      shiftTag: Value(shiftTag),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory FornadaEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FornadaEntry(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      productId: serializer.fromJson<String>(json['productId']),
      retailPacksQty: serializer.fromJson<int>(json['retailPacksQty']),
      bandejasQty: serializer.fromJson<int>(json['bandejasQty']),
      unitsPerPack: serializer.fromJson<int?>(json['unitsPerPack']),
      entryDate: serializer.fromJson<String>(json['entryDate']),
      isPromo: serializer.fromJson<bool>(json['isPromo']),
      promoType: serializer.fromJson<String>(json['promoType']),
      shiftTag: serializer.fromJson<String>(json['shiftTag']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'productId': serializer.toJson<String>(productId),
      'retailPacksQty': serializer.toJson<int>(retailPacksQty),
      'bandejasQty': serializer.toJson<int>(bandejasQty),
      'unitsPerPack': serializer.toJson<int?>(unitsPerPack),
      'entryDate': serializer.toJson<String>(entryDate),
      'isPromo': serializer.toJson<bool>(isPromo),
      'promoType': serializer.toJson<String>(promoType),
      'shiftTag': serializer.toJson<String>(shiftTag),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FornadaEntry copyWith({
    String? id,
    String? sessionId,
    String? productId,
    int? retailPacksQty,
    int? bandejasQty,
    Value<int?> unitsPerPack = const Value.absent(),
    String? entryDate,
    bool? isPromo,
    String? promoType,
    String? shiftTag,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => FornadaEntry(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    productId: productId ?? this.productId,
    retailPacksQty: retailPacksQty ?? this.retailPacksQty,
    bandejasQty: bandejasQty ?? this.bandejasQty,
    unitsPerPack: unitsPerPack.present ? unitsPerPack.value : this.unitsPerPack,
    entryDate: entryDate ?? this.entryDate,
    isPromo: isPromo ?? this.isPromo,
    promoType: promoType ?? this.promoType,
    shiftTag: shiftTag ?? this.shiftTag,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  FornadaEntry copyWithCompanion(FornadaEntriesCompanion data) {
    return FornadaEntry(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      productId: data.productId.present ? data.productId.value : this.productId,
      retailPacksQty: data.retailPacksQty.present
          ? data.retailPacksQty.value
          : this.retailPacksQty,
      bandejasQty: data.bandejasQty.present
          ? data.bandejasQty.value
          : this.bandejasQty,
      unitsPerPack: data.unitsPerPack.present
          ? data.unitsPerPack.value
          : this.unitsPerPack,
      entryDate: data.entryDate.present ? data.entryDate.value : this.entryDate,
      isPromo: data.isPromo.present ? data.isPromo.value : this.isPromo,
      promoType: data.promoType.present ? data.promoType.value : this.promoType,
      shiftTag: data.shiftTag.present ? data.shiftTag.value : this.shiftTag,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FornadaEntry(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('productId: $productId, ')
          ..write('retailPacksQty: $retailPacksQty, ')
          ..write('bandejasQty: $bandejasQty, ')
          ..write('unitsPerPack: $unitsPerPack, ')
          ..write('entryDate: $entryDate, ')
          ..write('isPromo: $isPromo, ')
          ..write('promoType: $promoType, ')
          ..write('shiftTag: $shiftTag, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    productId,
    retailPacksQty,
    bandejasQty,
    unitsPerPack,
    entryDate,
    isPromo,
    promoType,
    shiftTag,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FornadaEntry &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.productId == this.productId &&
          other.retailPacksQty == this.retailPacksQty &&
          other.bandejasQty == this.bandejasQty &&
          other.unitsPerPack == this.unitsPerPack &&
          other.entryDate == this.entryDate &&
          other.isPromo == this.isPromo &&
          other.promoType == this.promoType &&
          other.shiftTag == this.shiftTag &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class FornadaEntriesCompanion extends UpdateCompanion<FornadaEntry> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> productId;
  final Value<int> retailPacksQty;
  final Value<int> bandejasQty;
  final Value<int?> unitsPerPack;
  final Value<String> entryDate;
  final Value<bool> isPromo;
  final Value<String> promoType;
  final Value<String> shiftTag;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FornadaEntriesCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.productId = const Value.absent(),
    this.retailPacksQty = const Value.absent(),
    this.bandejasQty = const Value.absent(),
    this.unitsPerPack = const Value.absent(),
    this.entryDate = const Value.absent(),
    this.isPromo = const Value.absent(),
    this.promoType = const Value.absent(),
    this.shiftTag = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FornadaEntriesCompanion.insert({
    required String id,
    required String sessionId,
    required String productId,
    required int retailPacksQty,
    this.bandejasQty = const Value.absent(),
    this.unitsPerPack = const Value.absent(),
    required String entryDate,
    this.isPromo = const Value.absent(),
    this.promoType = const Value.absent(),
    this.shiftTag = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       productId = Value(productId),
       retailPacksQty = Value(retailPacksQty),
       entryDate = Value(entryDate);
  static Insertable<FornadaEntry> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? productId,
    Expression<int>? retailPacksQty,
    Expression<int>? bandejasQty,
    Expression<int>? unitsPerPack,
    Expression<String>? entryDate,
    Expression<bool>? isPromo,
    Expression<String>? promoType,
    Expression<String>? shiftTag,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (productId != null) 'product_id': productId,
      if (retailPacksQty != null) 'retail_packs_qty': retailPacksQty,
      if (bandejasQty != null) 'bandejas_qty': bandejasQty,
      if (unitsPerPack != null) 'units_per_pack': unitsPerPack,
      if (entryDate != null) 'entry_date': entryDate,
      if (isPromo != null) 'is_promo': isPromo,
      if (promoType != null) 'promo_type': promoType,
      if (shiftTag != null) 'shift_tag': shiftTag,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FornadaEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? productId,
    Value<int>? retailPacksQty,
    Value<int>? bandejasQty,
    Value<int?>? unitsPerPack,
    Value<String>? entryDate,
    Value<bool>? isPromo,
    Value<String>? promoType,
    Value<String>? shiftTag,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return FornadaEntriesCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      productId: productId ?? this.productId,
      retailPacksQty: retailPacksQty ?? this.retailPacksQty,
      bandejasQty: bandejasQty ?? this.bandejasQty,
      unitsPerPack: unitsPerPack ?? this.unitsPerPack,
      entryDate: entryDate ?? this.entryDate,
      isPromo: isPromo ?? this.isPromo,
      promoType: promoType ?? this.promoType,
      shiftTag: shiftTag ?? this.shiftTag,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (retailPacksQty.present) {
      map['retail_packs_qty'] = Variable<int>(retailPacksQty.value);
    }
    if (bandejasQty.present) {
      map['bandejas_qty'] = Variable<int>(bandejasQty.value);
    }
    if (unitsPerPack.present) {
      map['units_per_pack'] = Variable<int>(unitsPerPack.value);
    }
    if (entryDate.present) {
      map['entry_date'] = Variable<String>(entryDate.value);
    }
    if (isPromo.present) {
      map['is_promo'] = Variable<bool>(isPromo.value);
    }
    if (promoType.present) {
      map['promo_type'] = Variable<String>(promoType.value);
    }
    if (shiftTag.present) {
      map['shift_tag'] = Variable<String>(shiftTag.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FornadaEntriesCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('productId: $productId, ')
          ..write('retailPacksQty: $retailPacksQty, ')
          ..write('bandejasQty: $bandejasQty, ')
          ..write('unitsPerPack: $unitsPerPack, ')
          ..write('entryDate: $entryDate, ')
          ..write('isPromo: $isPromo, ')
          ..write('promoType: $promoType, ')
          ..write('shiftTag: $shiftTag, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PerdaEntriesTable extends PerdaEntries
    with TableInfo<$PerdaEntriesTable, PerdaEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PerdaEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _originDateMeta = const VerificationMeta(
    'originDate',
  );
  @override
  late final GeneratedColumn<String> originDate = GeneratedColumn<String>(
    'origin_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _loggedDateMeta = const VerificationMeta(
    'loggedDate',
  );
  @override
  late final GeneratedColumn<String> loggedDate = GeneratedColumn<String>(
    'logged_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _causeDateMeta = const VerificationMeta(
    'causeDate',
  );
  @override
  late final GeneratedColumn<String> causeDate = GeneratedColumn<String>(
    'cause_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openPackageIdMeta = const VerificationMeta(
    'openPackageId',
  );
  @override
  late final GeneratedColumn<String> openPackageId = GeneratedColumn<String>(
    'open_package_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _retailPacksQtyMeta = const VerificationMeta(
    'retailPacksQty',
  );
  @override
  late final GeneratedColumn<int> retailPacksQty = GeneratedColumn<int>(
    'retail_packs_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitsPerPackMeta = const VerificationMeta(
    'unitsPerPack',
  );
  @override
  late final GeneratedColumn<int> unitsPerPack = GeneratedColumn<int>(
    'units_per_pack',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _causeMeta = const VerificationMeta('cause');
  @override
  late final GeneratedColumn<String> cause = GeneratedColumn<String>(
    'cause',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Vencida'),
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    originDate,
    loggedDate,
    causeDate,
    openPackageId,
    retailPacksQty,
    unitsPerPack,
    cause,
    notes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'perda_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<PerdaEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('origin_date')) {
      context.handle(
        _originDateMeta,
        originDate.isAcceptableOrUnknown(data['origin_date']!, _originDateMeta),
      );
    } else if (isInserting) {
      context.missing(_originDateMeta);
    }
    if (data.containsKey('logged_date')) {
      context.handle(
        _loggedDateMeta,
        loggedDate.isAcceptableOrUnknown(data['logged_date']!, _loggedDateMeta),
      );
    } else if (isInserting) {
      context.missing(_loggedDateMeta);
    }
    if (data.containsKey('cause_date')) {
      context.handle(
        _causeDateMeta,
        causeDate.isAcceptableOrUnknown(data['cause_date']!, _causeDateMeta),
      );
    }
    if (data.containsKey('open_package_id')) {
      context.handle(
        _openPackageIdMeta,
        openPackageId.isAcceptableOrUnknown(
          data['open_package_id']!,
          _openPackageIdMeta,
        ),
      );
    }
    if (data.containsKey('retail_packs_qty')) {
      context.handle(
        _retailPacksQtyMeta,
        retailPacksQty.isAcceptableOrUnknown(
          data['retail_packs_qty']!,
          _retailPacksQtyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_retailPacksQtyMeta);
    }
    if (data.containsKey('units_per_pack')) {
      context.handle(
        _unitsPerPackMeta,
        unitsPerPack.isAcceptableOrUnknown(
          data['units_per_pack']!,
          _unitsPerPackMeta,
        ),
      );
    }
    if (data.containsKey('cause')) {
      context.handle(
        _causeMeta,
        cause.isAcceptableOrUnknown(data['cause']!, _causeMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PerdaEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PerdaEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      originDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin_date'],
      )!,
      loggedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logged_date'],
      )!,
      causeDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cause_date'],
      ),
      openPackageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}open_package_id'],
      ),
      retailPacksQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retail_packs_qty'],
      )!,
      unitsPerPack: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}units_per_pack'],
      ),
      cause: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cause'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PerdaEntriesTable createAlias(String alias) {
    return $PerdaEntriesTable(attachedDatabase, alias);
  }
}

class PerdaEntry extends DataClass implements Insertable<PerdaEntry> {
  final String id;
  final String productId;
  final String originDate;
  final String loggedDate;
  final String? causeDate;
  final String? openPackageId;
  final int retailPacksQty;
  final int? unitsPerPack;
  final String cause;
  final String? notes;
  final DateTime updatedAt;
  const PerdaEntry({
    required this.id,
    required this.productId,
    required this.originDate,
    required this.loggedDate,
    this.causeDate,
    this.openPackageId,
    required this.retailPacksQty,
    this.unitsPerPack,
    required this.cause,
    this.notes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['origin_date'] = Variable<String>(originDate);
    map['logged_date'] = Variable<String>(loggedDate);
    if (!nullToAbsent || causeDate != null) {
      map['cause_date'] = Variable<String>(causeDate);
    }
    if (!nullToAbsent || openPackageId != null) {
      map['open_package_id'] = Variable<String>(openPackageId);
    }
    map['retail_packs_qty'] = Variable<int>(retailPacksQty);
    if (!nullToAbsent || unitsPerPack != null) {
      map['units_per_pack'] = Variable<int>(unitsPerPack);
    }
    map['cause'] = Variable<String>(cause);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PerdaEntriesCompanion toCompanion(bool nullToAbsent) {
    return PerdaEntriesCompanion(
      id: Value(id),
      productId: Value(productId),
      originDate: Value(originDate),
      loggedDate: Value(loggedDate),
      causeDate: causeDate == null && nullToAbsent
          ? const Value.absent()
          : Value(causeDate),
      openPackageId: openPackageId == null && nullToAbsent
          ? const Value.absent()
          : Value(openPackageId),
      retailPacksQty: Value(retailPacksQty),
      unitsPerPack: unitsPerPack == null && nullToAbsent
          ? const Value.absent()
          : Value(unitsPerPack),
      cause: Value(cause),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      updatedAt: Value(updatedAt),
    );
  }

  factory PerdaEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PerdaEntry(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      originDate: serializer.fromJson<String>(json['originDate']),
      loggedDate: serializer.fromJson<String>(json['loggedDate']),
      causeDate: serializer.fromJson<String?>(json['causeDate']),
      openPackageId: serializer.fromJson<String?>(json['openPackageId']),
      retailPacksQty: serializer.fromJson<int>(json['retailPacksQty']),
      unitsPerPack: serializer.fromJson<int?>(json['unitsPerPack']),
      cause: serializer.fromJson<String>(json['cause']),
      notes: serializer.fromJson<String?>(json['notes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'originDate': serializer.toJson<String>(originDate),
      'loggedDate': serializer.toJson<String>(loggedDate),
      'causeDate': serializer.toJson<String?>(causeDate),
      'openPackageId': serializer.toJson<String?>(openPackageId),
      'retailPacksQty': serializer.toJson<int>(retailPacksQty),
      'unitsPerPack': serializer.toJson<int?>(unitsPerPack),
      'cause': serializer.toJson<String>(cause),
      'notes': serializer.toJson<String?>(notes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PerdaEntry copyWith({
    String? id,
    String? productId,
    String? originDate,
    String? loggedDate,
    Value<String?> causeDate = const Value.absent(),
    Value<String?> openPackageId = const Value.absent(),
    int? retailPacksQty,
    Value<int?> unitsPerPack = const Value.absent(),
    String? cause,
    Value<String?> notes = const Value.absent(),
    DateTime? updatedAt,
  }) => PerdaEntry(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    originDate: originDate ?? this.originDate,
    loggedDate: loggedDate ?? this.loggedDate,
    causeDate: causeDate.present ? causeDate.value : this.causeDate,
    openPackageId: openPackageId.present
        ? openPackageId.value
        : this.openPackageId,
    retailPacksQty: retailPacksQty ?? this.retailPacksQty,
    unitsPerPack: unitsPerPack.present ? unitsPerPack.value : this.unitsPerPack,
    cause: cause ?? this.cause,
    notes: notes.present ? notes.value : this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PerdaEntry copyWithCompanion(PerdaEntriesCompanion data) {
    return PerdaEntry(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      originDate: data.originDate.present
          ? data.originDate.value
          : this.originDate,
      loggedDate: data.loggedDate.present
          ? data.loggedDate.value
          : this.loggedDate,
      causeDate: data.causeDate.present ? data.causeDate.value : this.causeDate,
      openPackageId: data.openPackageId.present
          ? data.openPackageId.value
          : this.openPackageId,
      retailPacksQty: data.retailPacksQty.present
          ? data.retailPacksQty.value
          : this.retailPacksQty,
      unitsPerPack: data.unitsPerPack.present
          ? data.unitsPerPack.value
          : this.unitsPerPack,
      cause: data.cause.present ? data.cause.value : this.cause,
      notes: data.notes.present ? data.notes.value : this.notes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PerdaEntry(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('originDate: $originDate, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('causeDate: $causeDate, ')
          ..write('openPackageId: $openPackageId, ')
          ..write('retailPacksQty: $retailPacksQty, ')
          ..write('unitsPerPack: $unitsPerPack, ')
          ..write('cause: $cause, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    originDate,
    loggedDate,
    causeDate,
    openPackageId,
    retailPacksQty,
    unitsPerPack,
    cause,
    notes,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PerdaEntry &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.originDate == this.originDate &&
          other.loggedDate == this.loggedDate &&
          other.causeDate == this.causeDate &&
          other.openPackageId == this.openPackageId &&
          other.retailPacksQty == this.retailPacksQty &&
          other.unitsPerPack == this.unitsPerPack &&
          other.cause == this.cause &&
          other.notes == this.notes &&
          other.updatedAt == this.updatedAt);
}

class PerdaEntriesCompanion extends UpdateCompanion<PerdaEntry> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String> originDate;
  final Value<String> loggedDate;
  final Value<String?> causeDate;
  final Value<String?> openPackageId;
  final Value<int> retailPacksQty;
  final Value<int?> unitsPerPack;
  final Value<String> cause;
  final Value<String?> notes;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PerdaEntriesCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.originDate = const Value.absent(),
    this.loggedDate = const Value.absent(),
    this.causeDate = const Value.absent(),
    this.openPackageId = const Value.absent(),
    this.retailPacksQty = const Value.absent(),
    this.unitsPerPack = const Value.absent(),
    this.cause = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PerdaEntriesCompanion.insert({
    required String id,
    required String productId,
    required String originDate,
    required String loggedDate,
    this.causeDate = const Value.absent(),
    this.openPackageId = const Value.absent(),
    required int retailPacksQty,
    this.unitsPerPack = const Value.absent(),
    this.cause = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       originDate = Value(originDate),
       loggedDate = Value(loggedDate),
       retailPacksQty = Value(retailPacksQty);
  static Insertable<PerdaEntry> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? originDate,
    Expression<String>? loggedDate,
    Expression<String>? causeDate,
    Expression<String>? openPackageId,
    Expression<int>? retailPacksQty,
    Expression<int>? unitsPerPack,
    Expression<String>? cause,
    Expression<String>? notes,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (originDate != null) 'origin_date': originDate,
      if (loggedDate != null) 'logged_date': loggedDate,
      if (causeDate != null) 'cause_date': causeDate,
      if (openPackageId != null) 'open_package_id': openPackageId,
      if (retailPacksQty != null) 'retail_packs_qty': retailPacksQty,
      if (unitsPerPack != null) 'units_per_pack': unitsPerPack,
      if (cause != null) 'cause': cause,
      if (notes != null) 'notes': notes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PerdaEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String>? originDate,
    Value<String>? loggedDate,
    Value<String?>? causeDate,
    Value<String?>? openPackageId,
    Value<int>? retailPacksQty,
    Value<int?>? unitsPerPack,
    Value<String>? cause,
    Value<String?>? notes,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PerdaEntriesCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      originDate: originDate ?? this.originDate,
      loggedDate: loggedDate ?? this.loggedDate,
      causeDate: causeDate ?? this.causeDate,
      openPackageId: openPackageId ?? this.openPackageId,
      retailPacksQty: retailPacksQty ?? this.retailPacksQty,
      unitsPerPack: unitsPerPack ?? this.unitsPerPack,
      cause: cause ?? this.cause,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (originDate.present) {
      map['origin_date'] = Variable<String>(originDate.value);
    }
    if (loggedDate.present) {
      map['logged_date'] = Variable<String>(loggedDate.value);
    }
    if (causeDate.present) {
      map['cause_date'] = Variable<String>(causeDate.value);
    }
    if (openPackageId.present) {
      map['open_package_id'] = Variable<String>(openPackageId.value);
    }
    if (retailPacksQty.present) {
      map['retail_packs_qty'] = Variable<int>(retailPacksQty.value);
    }
    if (unitsPerPack.present) {
      map['units_per_pack'] = Variable<int>(unitsPerPack.value);
    }
    if (cause.present) {
      map['cause'] = Variable<String>(cause.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PerdaEntriesCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('originDate: $originDate, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('causeDate: $causeDate, ')
          ..write('openPackageId: $openPackageId, ')
          ..write('retailPacksQty: $retailPacksQty, ')
          ..write('unitsPerPack: $unitsPerPack, ')
          ..write('cause: $cause, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IndustrialCatalogTable extends IndustrialCatalog
    with TableInfo<$IndustrialCatalogTable, IndustrialCatalogItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndustrialCatalogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    barcode,
    name,
    brand,
    isActive,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'industrial_catalog';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndustrialCatalogItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IndustrialCatalogItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndustrialCatalogItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $IndustrialCatalogTable createAlias(String alias) {
    return $IndustrialCatalogTable(attachedDatabase, alias);
  }
}

class IndustrialCatalogItem extends DataClass
    implements Insertable<IndustrialCatalogItem> {
  final String id;
  final String barcode;
  final String name;
  final String brand;
  final bool isActive;
  final DateTime updatedAt;
  const IndustrialCatalogItem({
    required this.id,
    required this.barcode,
    required this.name,
    required this.brand,
    required this.isActive,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['barcode'] = Variable<String>(barcode);
    map['name'] = Variable<String>(name);
    map['brand'] = Variable<String>(brand);
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  IndustrialCatalogCompanion toCompanion(bool nullToAbsent) {
    return IndustrialCatalogCompanion(
      id: Value(id),
      barcode: Value(barcode),
      name: Value(name),
      brand: Value(brand),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
    );
  }

  factory IndustrialCatalogItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndustrialCatalogItem(
      id: serializer.fromJson<String>(json['id']),
      barcode: serializer.fromJson<String>(json['barcode']),
      name: serializer.fromJson<String>(json['name']),
      brand: serializer.fromJson<String>(json['brand']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'barcode': serializer.toJson<String>(barcode),
      'name': serializer.toJson<String>(name),
      'brand': serializer.toJson<String>(brand),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  IndustrialCatalogItem copyWith({
    String? id,
    String? barcode,
    String? name,
    String? brand,
    bool? isActive,
    DateTime? updatedAt,
  }) => IndustrialCatalogItem(
    id: id ?? this.id,
    barcode: barcode ?? this.barcode,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  IndustrialCatalogItem copyWithCompanion(IndustrialCatalogCompanion data) {
    return IndustrialCatalogItem(
      id: data.id.present ? data.id.value : this.id,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndustrialCatalogItem(')
          ..write('id: $id, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, barcode, name, brand, isActive, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndustrialCatalogItem &&
          other.id == this.id &&
          other.barcode == this.barcode &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class IndustrialCatalogCompanion
    extends UpdateCompanion<IndustrialCatalogItem> {
  final Value<String> id;
  final Value<String> barcode;
  final Value<String> name;
  final Value<String> brand;
  final Value<bool> isActive;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const IndustrialCatalogCompanion({
    this.id = const Value.absent(),
    this.barcode = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndustrialCatalogCompanion.insert({
    required String id,
    this.barcode = const Value.absent(),
    required String name,
    this.brand = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<IndustrialCatalogItem> custom({
    Expression<String>? id,
    Expression<String>? barcode,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<bool>? isActive,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (barcode != null) 'barcode': barcode,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndustrialCatalogCompanion copyWith({
    Value<String>? id,
    Value<String>? barcode,
    Value<String>? name,
    Value<String>? brand,
    Value<bool>? isActive,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return IndustrialCatalogCompanion(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndustrialCatalogCompanion(')
          ..write('id: $id, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IndustrialBreadsTable extends IndustrialBreads
    with TableInfo<$IndustrialBreadsTable, IndustrialBread> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndustrialBreadsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _catalogIdMeta = const VerificationMeta(
    'catalogId',
  );
  @override
  late final GeneratedColumn<String> catalogId = GeneratedColumn<String>(
    'catalog_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _initialQtyMeta = const VerificationMeta(
    'initialQty',
  );
  @override
  late final GeneratedColumn<int> initialQty = GeneratedColumn<int>(
    'initial_qty',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiryDateMeta = const VerificationMeta(
    'expiryDate',
  );
  @override
  late final GeneratedColumn<String> expiryDate = GeneratedColumn<String>(
    'expiry_date',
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
    requiredDuringInsert: false,
    defaultValue: const Constant('ativo'),
  );
  static const VerificationMeta _reducedAtMeta = const VerificationMeta(
    'reducedAt',
  );
  @override
  late final GeneratedColumn<String> reducedAt = GeneratedColumn<String>(
    'reduced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _batchOriginMeta = const VerificationMeta(
    'batchOrigin',
  );
  @override
  late final GeneratedColumn<String> batchOrigin = GeneratedColumn<String>(
    'batch_origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('prateleira_inicial'),
  );
  static const VerificationMeta _receivedDateMeta = const VerificationMeta(
    'receivedDate',
  );
  @override
  late final GeneratedColumn<String> receivedDate = GeneratedColumn<String>(
    'received_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedQtyMeta = const VerificationMeta(
    'receivedQty',
  );
  @override
  late final GeneratedColumn<int> receivedQty = GeneratedColumn<int>(
    'received_qty',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastCountedQtyMeta = const VerificationMeta(
    'lastCountedQty',
  );
  @override
  late final GeneratedColumn<int> lastCountedQty = GeneratedColumn<int>(
    'last_counted_qty',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastCountedAtMeta = const VerificationMeta(
    'lastCountedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastCountedAt =
      GeneratedColumn<DateTime>(
        'last_counted_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _discountEntryQtyMeta = const VerificationMeta(
    'discountEntryQty',
  );
  @override
  late final GeneratedColumn<int> discountEntryQty = GeneratedColumn<int>(
    'discount_entry_qty',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _closedAtMeta = const VerificationMeta(
    'closedAt',
  );
  @override
  late final GeneratedColumn<DateTime> closedAt = GeneratedColumn<DateTime>(
    'closed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _autoClosedMeta = const VerificationMeta(
    'autoClosed',
  );
  @override
  late final GeneratedColumn<bool> autoClosed = GeneratedColumn<bool>(
    'auto_closed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_closed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    catalogId,
    barcode,
    name,
    brand,
    quantity,
    initialQty,
    expiryDate,
    status,
    reducedAt,
    batchOrigin,
    receivedDate,
    receivedQty,
    lastCountedQty,
    lastCountedAt,
    discountEntryQty,
    closedAt,
    autoClosed,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'industrial_breads';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndustrialBread> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('catalog_id')) {
      context.handle(
        _catalogIdMeta,
        catalogId.isAcceptableOrUnknown(data['catalog_id']!, _catalogIdMeta),
      );
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    } else if (isInserting) {
      context.missing(_barcodeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('initial_qty')) {
      context.handle(
        _initialQtyMeta,
        initialQty.isAcceptableOrUnknown(data['initial_qty']!, _initialQtyMeta),
      );
    }
    if (data.containsKey('expiry_date')) {
      context.handle(
        _expiryDateMeta,
        expiryDate.isAcceptableOrUnknown(data['expiry_date']!, _expiryDateMeta),
      );
    } else if (isInserting) {
      context.missing(_expiryDateMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('reduced_at')) {
      context.handle(
        _reducedAtMeta,
        reducedAt.isAcceptableOrUnknown(data['reduced_at']!, _reducedAtMeta),
      );
    }
    if (data.containsKey('batch_origin')) {
      context.handle(
        _batchOriginMeta,
        batchOrigin.isAcceptableOrUnknown(
          data['batch_origin']!,
          _batchOriginMeta,
        ),
      );
    }
    if (data.containsKey('received_date')) {
      context.handle(
        _receivedDateMeta,
        receivedDate.isAcceptableOrUnknown(
          data['received_date']!,
          _receivedDateMeta,
        ),
      );
    }
    if (data.containsKey('received_qty')) {
      context.handle(
        _receivedQtyMeta,
        receivedQty.isAcceptableOrUnknown(
          data['received_qty']!,
          _receivedQtyMeta,
        ),
      );
    }
    if (data.containsKey('last_counted_qty')) {
      context.handle(
        _lastCountedQtyMeta,
        lastCountedQty.isAcceptableOrUnknown(
          data['last_counted_qty']!,
          _lastCountedQtyMeta,
        ),
      );
    }
    if (data.containsKey('last_counted_at')) {
      context.handle(
        _lastCountedAtMeta,
        lastCountedAt.isAcceptableOrUnknown(
          data['last_counted_at']!,
          _lastCountedAtMeta,
        ),
      );
    }
    if (data.containsKey('discount_entry_qty')) {
      context.handle(
        _discountEntryQtyMeta,
        discountEntryQty.isAcceptableOrUnknown(
          data['discount_entry_qty']!,
          _discountEntryQtyMeta,
        ),
      );
    }
    if (data.containsKey('closed_at')) {
      context.handle(
        _closedAtMeta,
        closedAt.isAcceptableOrUnknown(data['closed_at']!, _closedAtMeta),
      );
    }
    if (data.containsKey('auto_closed')) {
      context.handle(
        _autoClosedMeta,
        autoClosed.isAcceptableOrUnknown(data['auto_closed']!, _autoClosedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IndustrialBread map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndustrialBread(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      catalogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalog_id'],
      ),
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity'],
      )!,
      initialQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}initial_qty'],
      ),
      expiryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_date'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      reducedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reduced_at'],
      ),
      batchOrigin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_origin'],
      )!,
      receivedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}received_date'],
      ),
      receivedQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_qty'],
      ),
      lastCountedQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_counted_qty'],
      ),
      lastCountedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_counted_at'],
      ),
      discountEntryQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discount_entry_qty'],
      ),
      closedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}closed_at'],
      ),
      autoClosed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_closed'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $IndustrialBreadsTable createAlias(String alias) {
    return $IndustrialBreadsTable(attachedDatabase, alias);
  }
}

class IndustrialBread extends DataClass implements Insertable<IndustrialBread> {
  final String id;
  final String? catalogId;
  final String barcode;
  final String name;
  final String brand;
  final int quantity;
  final int? initialQty;
  final String expiryDate;
  final String status;
  final String? reducedAt;
  final String batchOrigin;
  final String? receivedDate;
  final int? receivedQty;
  final int? lastCountedQty;
  final DateTime? lastCountedAt;
  final int? discountEntryQty;
  final DateTime? closedAt;
  final bool autoClosed;
  final DateTime updatedAt;
  const IndustrialBread({
    required this.id,
    this.catalogId,
    required this.barcode,
    required this.name,
    required this.brand,
    required this.quantity,
    this.initialQty,
    required this.expiryDate,
    required this.status,
    this.reducedAt,
    required this.batchOrigin,
    this.receivedDate,
    this.receivedQty,
    this.lastCountedQty,
    this.lastCountedAt,
    this.discountEntryQty,
    this.closedAt,
    required this.autoClosed,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || catalogId != null) {
      map['catalog_id'] = Variable<String>(catalogId);
    }
    map['barcode'] = Variable<String>(barcode);
    map['name'] = Variable<String>(name);
    map['brand'] = Variable<String>(brand);
    map['quantity'] = Variable<int>(quantity);
    if (!nullToAbsent || initialQty != null) {
      map['initial_qty'] = Variable<int>(initialQty);
    }
    map['expiry_date'] = Variable<String>(expiryDate);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || reducedAt != null) {
      map['reduced_at'] = Variable<String>(reducedAt);
    }
    map['batch_origin'] = Variable<String>(batchOrigin);
    if (!nullToAbsent || receivedDate != null) {
      map['received_date'] = Variable<String>(receivedDate);
    }
    if (!nullToAbsent || receivedQty != null) {
      map['received_qty'] = Variable<int>(receivedQty);
    }
    if (!nullToAbsent || lastCountedQty != null) {
      map['last_counted_qty'] = Variable<int>(lastCountedQty);
    }
    if (!nullToAbsent || lastCountedAt != null) {
      map['last_counted_at'] = Variable<DateTime>(lastCountedAt);
    }
    if (!nullToAbsent || discountEntryQty != null) {
      map['discount_entry_qty'] = Variable<int>(discountEntryQty);
    }
    if (!nullToAbsent || closedAt != null) {
      map['closed_at'] = Variable<DateTime>(closedAt);
    }
    map['auto_closed'] = Variable<bool>(autoClosed);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  IndustrialBreadsCompanion toCompanion(bool nullToAbsent) {
    return IndustrialBreadsCompanion(
      id: Value(id),
      catalogId: catalogId == null && nullToAbsent
          ? const Value.absent()
          : Value(catalogId),
      barcode: Value(barcode),
      name: Value(name),
      brand: Value(brand),
      quantity: Value(quantity),
      initialQty: initialQty == null && nullToAbsent
          ? const Value.absent()
          : Value(initialQty),
      expiryDate: Value(expiryDate),
      status: Value(status),
      reducedAt: reducedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(reducedAt),
      batchOrigin: Value(batchOrigin),
      receivedDate: receivedDate == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedDate),
      receivedQty: receivedQty == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedQty),
      lastCountedQty: lastCountedQty == null && nullToAbsent
          ? const Value.absent()
          : Value(lastCountedQty),
      lastCountedAt: lastCountedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastCountedAt),
      discountEntryQty: discountEntryQty == null && nullToAbsent
          ? const Value.absent()
          : Value(discountEntryQty),
      closedAt: closedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(closedAt),
      autoClosed: Value(autoClosed),
      updatedAt: Value(updatedAt),
    );
  }

  factory IndustrialBread.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndustrialBread(
      id: serializer.fromJson<String>(json['id']),
      catalogId: serializer.fromJson<String?>(json['catalogId']),
      barcode: serializer.fromJson<String>(json['barcode']),
      name: serializer.fromJson<String>(json['name']),
      brand: serializer.fromJson<String>(json['brand']),
      quantity: serializer.fromJson<int>(json['quantity']),
      initialQty: serializer.fromJson<int?>(json['initialQty']),
      expiryDate: serializer.fromJson<String>(json['expiryDate']),
      status: serializer.fromJson<String>(json['status']),
      reducedAt: serializer.fromJson<String?>(json['reducedAt']),
      batchOrigin: serializer.fromJson<String>(json['batchOrigin']),
      receivedDate: serializer.fromJson<String?>(json['receivedDate']),
      receivedQty: serializer.fromJson<int?>(json['receivedQty']),
      lastCountedQty: serializer.fromJson<int?>(json['lastCountedQty']),
      lastCountedAt: serializer.fromJson<DateTime?>(json['lastCountedAt']),
      discountEntryQty: serializer.fromJson<int?>(json['discountEntryQty']),
      closedAt: serializer.fromJson<DateTime?>(json['closedAt']),
      autoClosed: serializer.fromJson<bool>(json['autoClosed']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'catalogId': serializer.toJson<String?>(catalogId),
      'barcode': serializer.toJson<String>(barcode),
      'name': serializer.toJson<String>(name),
      'brand': serializer.toJson<String>(brand),
      'quantity': serializer.toJson<int>(quantity),
      'initialQty': serializer.toJson<int?>(initialQty),
      'expiryDate': serializer.toJson<String>(expiryDate),
      'status': serializer.toJson<String>(status),
      'reducedAt': serializer.toJson<String?>(reducedAt),
      'batchOrigin': serializer.toJson<String>(batchOrigin),
      'receivedDate': serializer.toJson<String?>(receivedDate),
      'receivedQty': serializer.toJson<int?>(receivedQty),
      'lastCountedQty': serializer.toJson<int?>(lastCountedQty),
      'lastCountedAt': serializer.toJson<DateTime?>(lastCountedAt),
      'discountEntryQty': serializer.toJson<int?>(discountEntryQty),
      'closedAt': serializer.toJson<DateTime?>(closedAt),
      'autoClosed': serializer.toJson<bool>(autoClosed),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  IndustrialBread copyWith({
    String? id,
    Value<String?> catalogId = const Value.absent(),
    String? barcode,
    String? name,
    String? brand,
    int? quantity,
    Value<int?> initialQty = const Value.absent(),
    String? expiryDate,
    String? status,
    Value<String?> reducedAt = const Value.absent(),
    String? batchOrigin,
    Value<String?> receivedDate = const Value.absent(),
    Value<int?> receivedQty = const Value.absent(),
    Value<int?> lastCountedQty = const Value.absent(),
    Value<DateTime?> lastCountedAt = const Value.absent(),
    Value<int?> discountEntryQty = const Value.absent(),
    Value<DateTime?> closedAt = const Value.absent(),
    bool? autoClosed,
    DateTime? updatedAt,
  }) => IndustrialBread(
    id: id ?? this.id,
    catalogId: catalogId.present ? catalogId.value : this.catalogId,
    barcode: barcode ?? this.barcode,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    quantity: quantity ?? this.quantity,
    initialQty: initialQty.present ? initialQty.value : this.initialQty,
    expiryDate: expiryDate ?? this.expiryDate,
    status: status ?? this.status,
    reducedAt: reducedAt.present ? reducedAt.value : this.reducedAt,
    batchOrigin: batchOrigin ?? this.batchOrigin,
    receivedDate: receivedDate.present ? receivedDate.value : this.receivedDate,
    receivedQty: receivedQty.present ? receivedQty.value : this.receivedQty,
    lastCountedQty: lastCountedQty.present
        ? lastCountedQty.value
        : this.lastCountedQty,
    lastCountedAt: lastCountedAt.present
        ? lastCountedAt.value
        : this.lastCountedAt,
    discountEntryQty: discountEntryQty.present
        ? discountEntryQty.value
        : this.discountEntryQty,
    closedAt: closedAt.present ? closedAt.value : this.closedAt,
    autoClosed: autoClosed ?? this.autoClosed,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  IndustrialBread copyWithCompanion(IndustrialBreadsCompanion data) {
    return IndustrialBread(
      id: data.id.present ? data.id.value : this.id,
      catalogId: data.catalogId.present ? data.catalogId.value : this.catalogId,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      initialQty: data.initialQty.present
          ? data.initialQty.value
          : this.initialQty,
      expiryDate: data.expiryDate.present
          ? data.expiryDate.value
          : this.expiryDate,
      status: data.status.present ? data.status.value : this.status,
      reducedAt: data.reducedAt.present ? data.reducedAt.value : this.reducedAt,
      batchOrigin: data.batchOrigin.present
          ? data.batchOrigin.value
          : this.batchOrigin,
      receivedDate: data.receivedDate.present
          ? data.receivedDate.value
          : this.receivedDate,
      receivedQty: data.receivedQty.present
          ? data.receivedQty.value
          : this.receivedQty,
      lastCountedQty: data.lastCountedQty.present
          ? data.lastCountedQty.value
          : this.lastCountedQty,
      lastCountedAt: data.lastCountedAt.present
          ? data.lastCountedAt.value
          : this.lastCountedAt,
      discountEntryQty: data.discountEntryQty.present
          ? data.discountEntryQty.value
          : this.discountEntryQty,
      closedAt: data.closedAt.present ? data.closedAt.value : this.closedAt,
      autoClosed: data.autoClosed.present
          ? data.autoClosed.value
          : this.autoClosed,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndustrialBread(')
          ..write('id: $id, ')
          ..write('catalogId: $catalogId, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('quantity: $quantity, ')
          ..write('initialQty: $initialQty, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('status: $status, ')
          ..write('reducedAt: $reducedAt, ')
          ..write('batchOrigin: $batchOrigin, ')
          ..write('receivedDate: $receivedDate, ')
          ..write('receivedQty: $receivedQty, ')
          ..write('lastCountedQty: $lastCountedQty, ')
          ..write('lastCountedAt: $lastCountedAt, ')
          ..write('discountEntryQty: $discountEntryQty, ')
          ..write('closedAt: $closedAt, ')
          ..write('autoClosed: $autoClosed, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    catalogId,
    barcode,
    name,
    brand,
    quantity,
    initialQty,
    expiryDate,
    status,
    reducedAt,
    batchOrigin,
    receivedDate,
    receivedQty,
    lastCountedQty,
    lastCountedAt,
    discountEntryQty,
    closedAt,
    autoClosed,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndustrialBread &&
          other.id == this.id &&
          other.catalogId == this.catalogId &&
          other.barcode == this.barcode &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.quantity == this.quantity &&
          other.initialQty == this.initialQty &&
          other.expiryDate == this.expiryDate &&
          other.status == this.status &&
          other.reducedAt == this.reducedAt &&
          other.batchOrigin == this.batchOrigin &&
          other.receivedDate == this.receivedDate &&
          other.receivedQty == this.receivedQty &&
          other.lastCountedQty == this.lastCountedQty &&
          other.lastCountedAt == this.lastCountedAt &&
          other.discountEntryQty == this.discountEntryQty &&
          other.closedAt == this.closedAt &&
          other.autoClosed == this.autoClosed &&
          other.updatedAt == this.updatedAt);
}

class IndustrialBreadsCompanion extends UpdateCompanion<IndustrialBread> {
  final Value<String> id;
  final Value<String?> catalogId;
  final Value<String> barcode;
  final Value<String> name;
  final Value<String> brand;
  final Value<int> quantity;
  final Value<int?> initialQty;
  final Value<String> expiryDate;
  final Value<String> status;
  final Value<String?> reducedAt;
  final Value<String> batchOrigin;
  final Value<String?> receivedDate;
  final Value<int?> receivedQty;
  final Value<int?> lastCountedQty;
  final Value<DateTime?> lastCountedAt;
  final Value<int?> discountEntryQty;
  final Value<DateTime?> closedAt;
  final Value<bool> autoClosed;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const IndustrialBreadsCompanion({
    this.id = const Value.absent(),
    this.catalogId = const Value.absent(),
    this.barcode = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.quantity = const Value.absent(),
    this.initialQty = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.status = const Value.absent(),
    this.reducedAt = const Value.absent(),
    this.batchOrigin = const Value.absent(),
    this.receivedDate = const Value.absent(),
    this.receivedQty = const Value.absent(),
    this.lastCountedQty = const Value.absent(),
    this.lastCountedAt = const Value.absent(),
    this.discountEntryQty = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.autoClosed = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndustrialBreadsCompanion.insert({
    required String id,
    this.catalogId = const Value.absent(),
    required String barcode,
    required String name,
    this.brand = const Value.absent(),
    required int quantity,
    this.initialQty = const Value.absent(),
    required String expiryDate,
    this.status = const Value.absent(),
    this.reducedAt = const Value.absent(),
    this.batchOrigin = const Value.absent(),
    this.receivedDate = const Value.absent(),
    this.receivedQty = const Value.absent(),
    this.lastCountedQty = const Value.absent(),
    this.lastCountedAt = const Value.absent(),
    this.discountEntryQty = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.autoClosed = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       barcode = Value(barcode),
       name = Value(name),
       quantity = Value(quantity),
       expiryDate = Value(expiryDate);
  static Insertable<IndustrialBread> custom({
    Expression<String>? id,
    Expression<String>? catalogId,
    Expression<String>? barcode,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<int>? quantity,
    Expression<int>? initialQty,
    Expression<String>? expiryDate,
    Expression<String>? status,
    Expression<String>? reducedAt,
    Expression<String>? batchOrigin,
    Expression<String>? receivedDate,
    Expression<int>? receivedQty,
    Expression<int>? lastCountedQty,
    Expression<DateTime>? lastCountedAt,
    Expression<int>? discountEntryQty,
    Expression<DateTime>? closedAt,
    Expression<bool>? autoClosed,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (catalogId != null) 'catalog_id': catalogId,
      if (barcode != null) 'barcode': barcode,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (quantity != null) 'quantity': quantity,
      if (initialQty != null) 'initial_qty': initialQty,
      if (expiryDate != null) 'expiry_date': expiryDate,
      if (status != null) 'status': status,
      if (reducedAt != null) 'reduced_at': reducedAt,
      if (batchOrigin != null) 'batch_origin': batchOrigin,
      if (receivedDate != null) 'received_date': receivedDate,
      if (receivedQty != null) 'received_qty': receivedQty,
      if (lastCountedQty != null) 'last_counted_qty': lastCountedQty,
      if (lastCountedAt != null) 'last_counted_at': lastCountedAt,
      if (discountEntryQty != null) 'discount_entry_qty': discountEntryQty,
      if (closedAt != null) 'closed_at': closedAt,
      if (autoClosed != null) 'auto_closed': autoClosed,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndustrialBreadsCompanion copyWith({
    Value<String>? id,
    Value<String?>? catalogId,
    Value<String>? barcode,
    Value<String>? name,
    Value<String>? brand,
    Value<int>? quantity,
    Value<int?>? initialQty,
    Value<String>? expiryDate,
    Value<String>? status,
    Value<String?>? reducedAt,
    Value<String>? batchOrigin,
    Value<String?>? receivedDate,
    Value<int?>? receivedQty,
    Value<int?>? lastCountedQty,
    Value<DateTime?>? lastCountedAt,
    Value<int?>? discountEntryQty,
    Value<DateTime?>? closedAt,
    Value<bool>? autoClosed,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return IndustrialBreadsCompanion(
      id: id ?? this.id,
      catalogId: catalogId ?? this.catalogId,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      quantity: quantity ?? this.quantity,
      initialQty: initialQty ?? this.initialQty,
      expiryDate: expiryDate ?? this.expiryDate,
      status: status ?? this.status,
      reducedAt: reducedAt ?? this.reducedAt,
      batchOrigin: batchOrigin ?? this.batchOrigin,
      receivedDate: receivedDate ?? this.receivedDate,
      receivedQty: receivedQty ?? this.receivedQty,
      lastCountedQty: lastCountedQty ?? this.lastCountedQty,
      lastCountedAt: lastCountedAt ?? this.lastCountedAt,
      discountEntryQty: discountEntryQty ?? this.discountEntryQty,
      closedAt: closedAt ?? this.closedAt,
      autoClosed: autoClosed ?? this.autoClosed,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (catalogId.present) {
      map['catalog_id'] = Variable<String>(catalogId.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (initialQty.present) {
      map['initial_qty'] = Variable<int>(initialQty.value);
    }
    if (expiryDate.present) {
      map['expiry_date'] = Variable<String>(expiryDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (reducedAt.present) {
      map['reduced_at'] = Variable<String>(reducedAt.value);
    }
    if (batchOrigin.present) {
      map['batch_origin'] = Variable<String>(batchOrigin.value);
    }
    if (receivedDate.present) {
      map['received_date'] = Variable<String>(receivedDate.value);
    }
    if (receivedQty.present) {
      map['received_qty'] = Variable<int>(receivedQty.value);
    }
    if (lastCountedQty.present) {
      map['last_counted_qty'] = Variable<int>(lastCountedQty.value);
    }
    if (lastCountedAt.present) {
      map['last_counted_at'] = Variable<DateTime>(lastCountedAt.value);
    }
    if (discountEntryQty.present) {
      map['discount_entry_qty'] = Variable<int>(discountEntryQty.value);
    }
    if (closedAt.present) {
      map['closed_at'] = Variable<DateTime>(closedAt.value);
    }
    if (autoClosed.present) {
      map['auto_closed'] = Variable<bool>(autoClosed.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndustrialBreadsCompanion(')
          ..write('id: $id, ')
          ..write('catalogId: $catalogId, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('quantity: $quantity, ')
          ..write('initialQty: $initialQty, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('status: $status, ')
          ..write('reducedAt: $reducedAt, ')
          ..write('batchOrigin: $batchOrigin, ')
          ..write('receivedDate: $receivedDate, ')
          ..write('receivedQty: $receivedQty, ')
          ..write('lastCountedQty: $lastCountedQty, ')
          ..write('lastCountedAt: $lastCountedAt, ')
          ..write('discountEntryQty: $discountEntryQty, ')
          ..write('closedAt: $closedAt, ')
          ..write('autoClosed: $autoClosed, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CleaningTasksTable extends CleaningTasks
    with TableInfo<$CleaningTasksTable, CleaningTask> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CleaningTasksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _equipmentMeta = const VerificationMeta(
    'equipment',
  );
  @override
  late final GeneratedColumn<String> equipment = GeneratedColumn<String>(
    'equipment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _frequencyMeta = const VerificationMeta(
    'frequency',
  );
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
    'frequency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _triggerTimeMeta = const VerificationMeta(
    'triggerTime',
  );
  @override
  late final GeneratedColumn<String> triggerTime = GeneratedColumn<String>(
    'trigger_time',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toolsAndChemicalsMeta = const VerificationMeta(
    'toolsAndChemicals',
  );
  @override
  late final GeneratedColumn<String> toolsAndChemicals =
      GeneratedColumn<String>(
        'tools_and_chemicals',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _procedureTextMeta = const VerificationMeta(
    'procedureText',
  );
  @override
  late final GeneratedColumn<String> procedureText = GeneratedColumn<String>(
    'procedure_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    equipment,
    frequency,
    triggerTime,
    toolsAndChemicals,
    procedureText,
    isActive,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cleaning_tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<CleaningTask> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('equipment')) {
      context.handle(
        _equipmentMeta,
        equipment.isAcceptableOrUnknown(data['equipment']!, _equipmentMeta),
      );
    } else if (isInserting) {
      context.missing(_equipmentMeta);
    }
    if (data.containsKey('frequency')) {
      context.handle(
        _frequencyMeta,
        frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta),
      );
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('trigger_time')) {
      context.handle(
        _triggerTimeMeta,
        triggerTime.isAcceptableOrUnknown(
          data['trigger_time']!,
          _triggerTimeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_triggerTimeMeta);
    }
    if (data.containsKey('tools_and_chemicals')) {
      context.handle(
        _toolsAndChemicalsMeta,
        toolsAndChemicals.isAcceptableOrUnknown(
          data['tools_and_chemicals']!,
          _toolsAndChemicalsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_toolsAndChemicalsMeta);
    }
    if (data.containsKey('procedure_text')) {
      context.handle(
        _procedureTextMeta,
        procedureText.isAcceptableOrUnknown(
          data['procedure_text']!,
          _procedureTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_procedureTextMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CleaningTask map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CleaningTask(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      equipment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equipment'],
      )!,
      frequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency'],
      )!,
      triggerTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trigger_time'],
      )!,
      toolsAndChemicals: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tools_and_chemicals'],
      )!,
      procedureText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}procedure_text'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CleaningTasksTable createAlias(String alias) {
    return $CleaningTasksTable(attachedDatabase, alias);
  }
}

class CleaningTask extends DataClass implements Insertable<CleaningTask> {
  final String id;
  final String equipment;
  final String frequency;
  final String triggerTime;
  final String toolsAndChemicals;
  final String procedureText;
  final bool isActive;
  final DateTime updatedAt;
  const CleaningTask({
    required this.id,
    required this.equipment,
    required this.frequency,
    required this.triggerTime,
    required this.toolsAndChemicals,
    required this.procedureText,
    required this.isActive,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['equipment'] = Variable<String>(equipment);
    map['frequency'] = Variable<String>(frequency);
    map['trigger_time'] = Variable<String>(triggerTime);
    map['tools_and_chemicals'] = Variable<String>(toolsAndChemicals);
    map['procedure_text'] = Variable<String>(procedureText);
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CleaningTasksCompanion toCompanion(bool nullToAbsent) {
    return CleaningTasksCompanion(
      id: Value(id),
      equipment: Value(equipment),
      frequency: Value(frequency),
      triggerTime: Value(triggerTime),
      toolsAndChemicals: Value(toolsAndChemicals),
      procedureText: Value(procedureText),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
    );
  }

  factory CleaningTask.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CleaningTask(
      id: serializer.fromJson<String>(json['id']),
      equipment: serializer.fromJson<String>(json['equipment']),
      frequency: serializer.fromJson<String>(json['frequency']),
      triggerTime: serializer.fromJson<String>(json['triggerTime']),
      toolsAndChemicals: serializer.fromJson<String>(json['toolsAndChemicals']),
      procedureText: serializer.fromJson<String>(json['procedureText']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'equipment': serializer.toJson<String>(equipment),
      'frequency': serializer.toJson<String>(frequency),
      'triggerTime': serializer.toJson<String>(triggerTime),
      'toolsAndChemicals': serializer.toJson<String>(toolsAndChemicals),
      'procedureText': serializer.toJson<String>(procedureText),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CleaningTask copyWith({
    String? id,
    String? equipment,
    String? frequency,
    String? triggerTime,
    String? toolsAndChemicals,
    String? procedureText,
    bool? isActive,
    DateTime? updatedAt,
  }) => CleaningTask(
    id: id ?? this.id,
    equipment: equipment ?? this.equipment,
    frequency: frequency ?? this.frequency,
    triggerTime: triggerTime ?? this.triggerTime,
    toolsAndChemicals: toolsAndChemicals ?? this.toolsAndChemicals,
    procedureText: procedureText ?? this.procedureText,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CleaningTask copyWithCompanion(CleaningTasksCompanion data) {
    return CleaningTask(
      id: data.id.present ? data.id.value : this.id,
      equipment: data.equipment.present ? data.equipment.value : this.equipment,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      triggerTime: data.triggerTime.present
          ? data.triggerTime.value
          : this.triggerTime,
      toolsAndChemicals: data.toolsAndChemicals.present
          ? data.toolsAndChemicals.value
          : this.toolsAndChemicals,
      procedureText: data.procedureText.present
          ? data.procedureText.value
          : this.procedureText,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CleaningTask(')
          ..write('id: $id, ')
          ..write('equipment: $equipment, ')
          ..write('frequency: $frequency, ')
          ..write('triggerTime: $triggerTime, ')
          ..write('toolsAndChemicals: $toolsAndChemicals, ')
          ..write('procedureText: $procedureText, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    equipment,
    frequency,
    triggerTime,
    toolsAndChemicals,
    procedureText,
    isActive,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CleaningTask &&
          other.id == this.id &&
          other.equipment == this.equipment &&
          other.frequency == this.frequency &&
          other.triggerTime == this.triggerTime &&
          other.toolsAndChemicals == this.toolsAndChemicals &&
          other.procedureText == this.procedureText &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class CleaningTasksCompanion extends UpdateCompanion<CleaningTask> {
  final Value<String> id;
  final Value<String> equipment;
  final Value<String> frequency;
  final Value<String> triggerTime;
  final Value<String> toolsAndChemicals;
  final Value<String> procedureText;
  final Value<bool> isActive;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CleaningTasksCompanion({
    this.id = const Value.absent(),
    this.equipment = const Value.absent(),
    this.frequency = const Value.absent(),
    this.triggerTime = const Value.absent(),
    this.toolsAndChemicals = const Value.absent(),
    this.procedureText = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CleaningTasksCompanion.insert({
    required String id,
    required String equipment,
    required String frequency,
    required String triggerTime,
    required String toolsAndChemicals,
    required String procedureText,
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       equipment = Value(equipment),
       frequency = Value(frequency),
       triggerTime = Value(triggerTime),
       toolsAndChemicals = Value(toolsAndChemicals),
       procedureText = Value(procedureText);
  static Insertable<CleaningTask> custom({
    Expression<String>? id,
    Expression<String>? equipment,
    Expression<String>? frequency,
    Expression<String>? triggerTime,
    Expression<String>? toolsAndChemicals,
    Expression<String>? procedureText,
    Expression<bool>? isActive,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (equipment != null) 'equipment': equipment,
      if (frequency != null) 'frequency': frequency,
      if (triggerTime != null) 'trigger_time': triggerTime,
      if (toolsAndChemicals != null) 'tools_and_chemicals': toolsAndChemicals,
      if (procedureText != null) 'procedure_text': procedureText,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CleaningTasksCompanion copyWith({
    Value<String>? id,
    Value<String>? equipment,
    Value<String>? frequency,
    Value<String>? triggerTime,
    Value<String>? toolsAndChemicals,
    Value<String>? procedureText,
    Value<bool>? isActive,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CleaningTasksCompanion(
      id: id ?? this.id,
      equipment: equipment ?? this.equipment,
      frequency: frequency ?? this.frequency,
      triggerTime: triggerTime ?? this.triggerTime,
      toolsAndChemicals: toolsAndChemicals ?? this.toolsAndChemicals,
      procedureText: procedureText ?? this.procedureText,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (equipment.present) {
      map['equipment'] = Variable<String>(equipment.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (triggerTime.present) {
      map['trigger_time'] = Variable<String>(triggerTime.value);
    }
    if (toolsAndChemicals.present) {
      map['tools_and_chemicals'] = Variable<String>(toolsAndChemicals.value);
    }
    if (procedureText.present) {
      map['procedure_text'] = Variable<String>(procedureText.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CleaningTasksCompanion(')
          ..write('id: $id, ')
          ..write('equipment: $equipment, ')
          ..write('frequency: $frequency, ')
          ..write('triggerTime: $triggerTime, ')
          ..write('toolsAndChemicals: $toolsAndChemicals, ')
          ..write('procedureText: $procedureText, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CleaningLogsTable extends CleaningLogs
    with TableInfo<$CleaningLogsTable, CleaningLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CleaningLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cleaning_tasks (id)',
    ),
  );
  static const VerificationMeta _scheduledDateMeta = const VerificationMeta(
    'scheduledDate',
  );
  @override
  late final GeneratedColumn<String> scheduledDate = GeneratedColumn<String>(
    'scheduled_date',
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
  static const VerificationMeta _delayNoteMeta = const VerificationMeta(
    'delayNote',
  );
  @override
  late final GeneratedColumn<String> delayNote = GeneratedColumn<String>(
    'delay_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loggedAtMeta = const VerificationMeta(
    'loggedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
    'logged_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    taskId,
    scheduledDate,
    status,
    delayNote,
    loggedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cleaning_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<CleaningLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('scheduled_date')) {
      context.handle(
        _scheduledDateMeta,
        scheduledDate.isAcceptableOrUnknown(
          data['scheduled_date']!,
          _scheduledDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledDateMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('delay_note')) {
      context.handle(
        _delayNoteMeta,
        delayNote.isAcceptableOrUnknown(data['delay_note']!, _delayNoteMeta),
      );
    }
    if (data.containsKey('logged_at')) {
      context.handle(
        _loggedAtMeta,
        loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CleaningLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CleaningLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      scheduledDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheduled_date'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      delayNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}delay_note'],
      ),
      loggedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}logged_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CleaningLogsTable createAlias(String alias) {
    return $CleaningLogsTable(attachedDatabase, alias);
  }
}

class CleaningLog extends DataClass implements Insertable<CleaningLog> {
  final String id;
  final String taskId;
  final String scheduledDate;
  final String status;
  final String? delayNote;
  final DateTime loggedAt;
  final DateTime updatedAt;
  const CleaningLog({
    required this.id,
    required this.taskId,
    required this.scheduledDate,
    required this.status,
    this.delayNote,
    required this.loggedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['task_id'] = Variable<String>(taskId);
    map['scheduled_date'] = Variable<String>(scheduledDate);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || delayNote != null) {
      map['delay_note'] = Variable<String>(delayNote);
    }
    map['logged_at'] = Variable<DateTime>(loggedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CleaningLogsCompanion toCompanion(bool nullToAbsent) {
    return CleaningLogsCompanion(
      id: Value(id),
      taskId: Value(taskId),
      scheduledDate: Value(scheduledDate),
      status: Value(status),
      delayNote: delayNote == null && nullToAbsent
          ? const Value.absent()
          : Value(delayNote),
      loggedAt: Value(loggedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CleaningLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CleaningLog(
      id: serializer.fromJson<String>(json['id']),
      taskId: serializer.fromJson<String>(json['taskId']),
      scheduledDate: serializer.fromJson<String>(json['scheduledDate']),
      status: serializer.fromJson<String>(json['status']),
      delayNote: serializer.fromJson<String?>(json['delayNote']),
      loggedAt: serializer.fromJson<DateTime>(json['loggedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'taskId': serializer.toJson<String>(taskId),
      'scheduledDate': serializer.toJson<String>(scheduledDate),
      'status': serializer.toJson<String>(status),
      'delayNote': serializer.toJson<String?>(delayNote),
      'loggedAt': serializer.toJson<DateTime>(loggedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CleaningLog copyWith({
    String? id,
    String? taskId,
    String? scheduledDate,
    String? status,
    Value<String?> delayNote = const Value.absent(),
    DateTime? loggedAt,
    DateTime? updatedAt,
  }) => CleaningLog(
    id: id ?? this.id,
    taskId: taskId ?? this.taskId,
    scheduledDate: scheduledDate ?? this.scheduledDate,
    status: status ?? this.status,
    delayNote: delayNote.present ? delayNote.value : this.delayNote,
    loggedAt: loggedAt ?? this.loggedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CleaningLog copyWithCompanion(CleaningLogsCompanion data) {
    return CleaningLog(
      id: data.id.present ? data.id.value : this.id,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      scheduledDate: data.scheduledDate.present
          ? data.scheduledDate.value
          : this.scheduledDate,
      status: data.status.present ? data.status.value : this.status,
      delayNote: data.delayNote.present ? data.delayNote.value : this.delayNote,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CleaningLog(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('status: $status, ')
          ..write('delayNote: $delayNote, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    taskId,
    scheduledDate,
    status,
    delayNote,
    loggedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CleaningLog &&
          other.id == this.id &&
          other.taskId == this.taskId &&
          other.scheduledDate == this.scheduledDate &&
          other.status == this.status &&
          other.delayNote == this.delayNote &&
          other.loggedAt == this.loggedAt &&
          other.updatedAt == this.updatedAt);
}

class CleaningLogsCompanion extends UpdateCompanion<CleaningLog> {
  final Value<String> id;
  final Value<String> taskId;
  final Value<String> scheduledDate;
  final Value<String> status;
  final Value<String?> delayNote;
  final Value<DateTime> loggedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CleaningLogsCompanion({
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.status = const Value.absent(),
    this.delayNote = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CleaningLogsCompanion.insert({
    required String id,
    required String taskId,
    required String scheduledDate,
    required String status,
    this.delayNote = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       taskId = Value(taskId),
       scheduledDate = Value(scheduledDate),
       status = Value(status);
  static Insertable<CleaningLog> custom({
    Expression<String>? id,
    Expression<String>? taskId,
    Expression<String>? scheduledDate,
    Expression<String>? status,
    Expression<String>? delayNote,
    Expression<DateTime>? loggedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (scheduledDate != null) 'scheduled_date': scheduledDate,
      if (status != null) 'status': status,
      if (delayNote != null) 'delay_note': delayNote,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CleaningLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? taskId,
    Value<String>? scheduledDate,
    Value<String>? status,
    Value<String?>? delayNote,
    Value<DateTime>? loggedAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CleaningLogsCompanion(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      status: status ?? this.status,
      delayNote: delayNote ?? this.delayNote,
      loggedAt: loggedAt ?? this.loggedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (scheduledDate.present) {
      map['scheduled_date'] = Variable<String>(scheduledDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (delayNote.present) {
      map['delay_note'] = Variable<String>(delayNote.value);
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CleaningLogsCompanion(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('status: $status, ')
          ..write('delayNote: $delayNote, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockAlertsTable extends StockAlerts
    with TableInfo<$StockAlertsTable, StockAlert> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockAlertsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemTypeMeta = const VerificationMeta(
    'itemType',
  );
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
    'item_type',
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
    requiredDuringInsert: false,
    defaultValue: const Constant('aviso'),
  );
  static const VerificationMeta _daysRemainingEstMeta = const VerificationMeta(
    'daysRemainingEst',
  );
  @override
  late final GeneratedColumn<double> daysRemainingEst = GeneratedColumn<double>(
    'days_remaining_est',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resolutionReasonMeta = const VerificationMeta(
    'resolutionReason',
  );
  @override
  late final GeneratedColumn<String> resolutionReason = GeneratedColumn<String>(
    'resolution_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resolvedAtMeta = const VerificationMeta(
    'resolvedAt',
  );
  @override
  late final GeneratedColumn<DateTime> resolvedAt = GeneratedColumn<DateTime>(
    'resolved_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    itemId,
    itemType,
    status,
    daysRemainingEst,
    message,
    resolutionReason,
    resolvedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_alerts';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockAlert> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('item_type')) {
      context.handle(
        _itemTypeMeta,
        itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('days_remaining_est')) {
      context.handle(
        _daysRemainingEstMeta,
        daysRemainingEst.isAcceptableOrUnknown(
          data['days_remaining_est']!,
          _daysRemainingEstMeta,
        ),
      );
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    if (data.containsKey('resolution_reason')) {
      context.handle(
        _resolutionReasonMeta,
        resolutionReason.isAcceptableOrUnknown(
          data['resolution_reason']!,
          _resolutionReasonMeta,
        ),
      );
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
        _resolvedAtMeta,
        resolvedAt.isAcceptableOrUnknown(data['resolved_at']!, _resolvedAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StockAlert map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockAlert(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      itemType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      daysRemainingEst: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}days_remaining_est'],
      ),
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      resolutionReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolution_reason'],
      ),
      resolvedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}resolved_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StockAlertsTable createAlias(String alias) {
    return $StockAlertsTable(attachedDatabase, alias);
  }
}

class StockAlert extends DataClass implements Insertable<StockAlert> {
  final String id;
  final String itemId;
  final String itemType;
  final String status;
  final double? daysRemainingEst;
  final String message;
  final String? resolutionReason;
  final DateTime? resolvedAt;
  final DateTime updatedAt;
  const StockAlert({
    required this.id,
    required this.itemId,
    required this.itemType,
    required this.status,
    this.daysRemainingEst,
    required this.message,
    this.resolutionReason,
    this.resolvedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['item_id'] = Variable<String>(itemId);
    map['item_type'] = Variable<String>(itemType);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || daysRemainingEst != null) {
      map['days_remaining_est'] = Variable<double>(daysRemainingEst);
    }
    map['message'] = Variable<String>(message);
    if (!nullToAbsent || resolutionReason != null) {
      map['resolution_reason'] = Variable<String>(resolutionReason);
    }
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  StockAlertsCompanion toCompanion(bool nullToAbsent) {
    return StockAlertsCompanion(
      id: Value(id),
      itemId: Value(itemId),
      itemType: Value(itemType),
      status: Value(status),
      daysRemainingEst: daysRemainingEst == null && nullToAbsent
          ? const Value.absent()
          : Value(daysRemainingEst),
      message: Value(message),
      resolutionReason: resolutionReason == null && nullToAbsent
          ? const Value.absent()
          : Value(resolutionReason),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory StockAlert.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockAlert(
      id: serializer.fromJson<String>(json['id']),
      itemId: serializer.fromJson<String>(json['itemId']),
      itemType: serializer.fromJson<String>(json['itemType']),
      status: serializer.fromJson<String>(json['status']),
      daysRemainingEst: serializer.fromJson<double?>(json['daysRemainingEst']),
      message: serializer.fromJson<String>(json['message']),
      resolutionReason: serializer.fromJson<String?>(json['resolutionReason']),
      resolvedAt: serializer.fromJson<DateTime?>(json['resolvedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'itemId': serializer.toJson<String>(itemId),
      'itemType': serializer.toJson<String>(itemType),
      'status': serializer.toJson<String>(status),
      'daysRemainingEst': serializer.toJson<double?>(daysRemainingEst),
      'message': serializer.toJson<String>(message),
      'resolutionReason': serializer.toJson<String?>(resolutionReason),
      'resolvedAt': serializer.toJson<DateTime?>(resolvedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  StockAlert copyWith({
    String? id,
    String? itemId,
    String? itemType,
    String? status,
    Value<double?> daysRemainingEst = const Value.absent(),
    String? message,
    Value<String?> resolutionReason = const Value.absent(),
    Value<DateTime?> resolvedAt = const Value.absent(),
    DateTime? updatedAt,
  }) => StockAlert(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    itemType: itemType ?? this.itemType,
    status: status ?? this.status,
    daysRemainingEst: daysRemainingEst.present
        ? daysRemainingEst.value
        : this.daysRemainingEst,
    message: message ?? this.message,
    resolutionReason: resolutionReason.present
        ? resolutionReason.value
        : this.resolutionReason,
    resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StockAlert copyWithCompanion(StockAlertsCompanion data) {
    return StockAlert(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      status: data.status.present ? data.status.value : this.status,
      daysRemainingEst: data.daysRemainingEst.present
          ? data.daysRemainingEst.value
          : this.daysRemainingEst,
      message: data.message.present ? data.message.value : this.message,
      resolutionReason: data.resolutionReason.present
          ? data.resolutionReason.value
          : this.resolutionReason,
      resolvedAt: data.resolvedAt.present
          ? data.resolvedAt.value
          : this.resolvedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockAlert(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('itemType: $itemType, ')
          ..write('status: $status, ')
          ..write('daysRemainingEst: $daysRemainingEst, ')
          ..write('message: $message, ')
          ..write('resolutionReason: $resolutionReason, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    itemId,
    itemType,
    status,
    daysRemainingEst,
    message,
    resolutionReason,
    resolvedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockAlert &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.itemType == this.itemType &&
          other.status == this.status &&
          other.daysRemainingEst == this.daysRemainingEst &&
          other.message == this.message &&
          other.resolutionReason == this.resolutionReason &&
          other.resolvedAt == this.resolvedAt &&
          other.updatedAt == this.updatedAt);
}

class StockAlertsCompanion extends UpdateCompanion<StockAlert> {
  final Value<String> id;
  final Value<String> itemId;
  final Value<String> itemType;
  final Value<String> status;
  final Value<double?> daysRemainingEst;
  final Value<String> message;
  final Value<String?> resolutionReason;
  final Value<DateTime?> resolvedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const StockAlertsCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.itemType = const Value.absent(),
    this.status = const Value.absent(),
    this.daysRemainingEst = const Value.absent(),
    this.message = const Value.absent(),
    this.resolutionReason = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockAlertsCompanion.insert({
    required String id,
    required String itemId,
    required String itemType,
    this.status = const Value.absent(),
    this.daysRemainingEst = const Value.absent(),
    required String message,
    this.resolutionReason = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       itemId = Value(itemId),
       itemType = Value(itemType),
       message = Value(message);
  static Insertable<StockAlert> custom({
    Expression<String>? id,
    Expression<String>? itemId,
    Expression<String>? itemType,
    Expression<String>? status,
    Expression<double>? daysRemainingEst,
    Expression<String>? message,
    Expression<String>? resolutionReason,
    Expression<DateTime>? resolvedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (itemType != null) 'item_type': itemType,
      if (status != null) 'status': status,
      if (daysRemainingEst != null) 'days_remaining_est': daysRemainingEst,
      if (message != null) 'message': message,
      if (resolutionReason != null) 'resolution_reason': resolutionReason,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockAlertsCompanion copyWith({
    Value<String>? id,
    Value<String>? itemId,
    Value<String>? itemType,
    Value<String>? status,
    Value<double?>? daysRemainingEst,
    Value<String>? message,
    Value<String?>? resolutionReason,
    Value<DateTime?>? resolvedAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return StockAlertsCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      itemType: itemType ?? this.itemType,
      status: status ?? this.status,
      daysRemainingEst: daysRemainingEst ?? this.daysRemainingEst,
      message: message ?? this.message,
      resolutionReason: resolutionReason ?? this.resolutionReason,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (daysRemainingEst.present) {
      map['days_remaining_est'] = Variable<double>(daysRemainingEst.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (resolutionReason.present) {
      map['resolution_reason'] = Variable<String>(resolutionReason.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockAlertsCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('itemType: $itemType, ')
          ..write('status: $status, ')
          ..write('daysRemainingEst: $daysRemainingEst, ')
          ..write('message: $message, ')
          ..write('resolutionReason: $resolutionReason, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailyContextsTable extends DailyContexts
    with TableInfo<$DailyContextsTable, DailyContext> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyContextsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateIsoMeta = const VerificationMeta(
    'dateIso',
  );
  @override
  late final GeneratedColumn<String> dateIso = GeneratedColumn<String>(
    'date_iso',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weatherMeta = const VerificationMeta(
    'weather',
  );
  @override
  late final GeneratedColumn<String> weather = GeneratedColumn<String>(
    'weather',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('normal'),
  );
  static const VerificationMeta _eveningSupervisorDiscountMeta =
      const VerificationMeta('eveningSupervisorDiscount');
  @override
  late final GeneratedColumn<bool> eveningSupervisorDiscount =
      GeneratedColumn<bool>(
        'evening_supervisor_discount',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("evening_supervisor_discount" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _isChurchEventMeta = const VerificationMeta(
    'isChurchEvent',
  );
  @override
  late final GeneratedColumn<bool> isChurchEvent = GeneratedColumn<bool>(
    'is_church_event',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_church_event" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isAnomalyMeta = const VerificationMeta(
    'isAnomaly',
  );
  @override
  late final GeneratedColumn<bool> isAnomaly = GeneratedColumn<bool>(
    'is_anomaly',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_anomaly" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _anomalyReasonMeta = const VerificationMeta(
    'anomalyReason',
  );
  @override
  late final GeneratedColumn<String> anomalyReason = GeneratedColumn<String>(
    'anomaly_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labNoteMeta = const VerificationMeta(
    'labNote',
  );
  @override
  late final GeneratedColumn<String> labNote = GeneratedColumn<String>(
    'lab_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    dateIso,
    weather,
    eveningSupervisorDiscount,
    isChurchEvent,
    isAnomaly,
    anomalyReason,
    labNote,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_contexts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyContext> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('date_iso')) {
      context.handle(
        _dateIsoMeta,
        dateIso.isAcceptableOrUnknown(data['date_iso']!, _dateIsoMeta),
      );
    } else if (isInserting) {
      context.missing(_dateIsoMeta);
    }
    if (data.containsKey('weather')) {
      context.handle(
        _weatherMeta,
        weather.isAcceptableOrUnknown(data['weather']!, _weatherMeta),
      );
    }
    if (data.containsKey('evening_supervisor_discount')) {
      context.handle(
        _eveningSupervisorDiscountMeta,
        eveningSupervisorDiscount.isAcceptableOrUnknown(
          data['evening_supervisor_discount']!,
          _eveningSupervisorDiscountMeta,
        ),
      );
    }
    if (data.containsKey('is_church_event')) {
      context.handle(
        _isChurchEventMeta,
        isChurchEvent.isAcceptableOrUnknown(
          data['is_church_event']!,
          _isChurchEventMeta,
        ),
      );
    }
    if (data.containsKey('is_anomaly')) {
      context.handle(
        _isAnomalyMeta,
        isAnomaly.isAcceptableOrUnknown(data['is_anomaly']!, _isAnomalyMeta),
      );
    }
    if (data.containsKey('anomaly_reason')) {
      context.handle(
        _anomalyReasonMeta,
        anomalyReason.isAcceptableOrUnknown(
          data['anomaly_reason']!,
          _anomalyReasonMeta,
        ),
      );
    }
    if (data.containsKey('lab_note')) {
      context.handle(
        _labNoteMeta,
        labNote.isAcceptableOrUnknown(data['lab_note']!, _labNoteMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DailyContext map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyContext(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      dateIso: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_iso'],
      )!,
      weather: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}weather'],
      )!,
      eveningSupervisorDiscount: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}evening_supervisor_discount'],
      )!,
      isChurchEvent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_church_event'],
      )!,
      isAnomaly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_anomaly'],
      )!,
      anomalyReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anomaly_reason'],
      ),
      labNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lab_note'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DailyContextsTable createAlias(String alias) {
    return $DailyContextsTable(attachedDatabase, alias);
  }
}

class DailyContext extends DataClass implements Insertable<DailyContext> {
  final String id;
  final String dateIso;
  final String weather;
  final bool eveningSupervisorDiscount;
  final bool isChurchEvent;
  final bool isAnomaly;
  final String? anomalyReason;
  final String? labNote;
  final DateTime updatedAt;
  const DailyContext({
    required this.id,
    required this.dateIso,
    required this.weather,
    required this.eveningSupervisorDiscount,
    required this.isChurchEvent,
    required this.isAnomaly,
    this.anomalyReason,
    this.labNote,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['date_iso'] = Variable<String>(dateIso);
    map['weather'] = Variable<String>(weather);
    map['evening_supervisor_discount'] = Variable<bool>(
      eveningSupervisorDiscount,
    );
    map['is_church_event'] = Variable<bool>(isChurchEvent);
    map['is_anomaly'] = Variable<bool>(isAnomaly);
    if (!nullToAbsent || anomalyReason != null) {
      map['anomaly_reason'] = Variable<String>(anomalyReason);
    }
    if (!nullToAbsent || labNote != null) {
      map['lab_note'] = Variable<String>(labNote);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DailyContextsCompanion toCompanion(bool nullToAbsent) {
    return DailyContextsCompanion(
      id: Value(id),
      dateIso: Value(dateIso),
      weather: Value(weather),
      eveningSupervisorDiscount: Value(eveningSupervisorDiscount),
      isChurchEvent: Value(isChurchEvent),
      isAnomaly: Value(isAnomaly),
      anomalyReason: anomalyReason == null && nullToAbsent
          ? const Value.absent()
          : Value(anomalyReason),
      labNote: labNote == null && nullToAbsent
          ? const Value.absent()
          : Value(labNote),
      updatedAt: Value(updatedAt),
    );
  }

  factory DailyContext.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyContext(
      id: serializer.fromJson<String>(json['id']),
      dateIso: serializer.fromJson<String>(json['dateIso']),
      weather: serializer.fromJson<String>(json['weather']),
      eveningSupervisorDiscount: serializer.fromJson<bool>(
        json['eveningSupervisorDiscount'],
      ),
      isChurchEvent: serializer.fromJson<bool>(json['isChurchEvent']),
      isAnomaly: serializer.fromJson<bool>(json['isAnomaly']),
      anomalyReason: serializer.fromJson<String?>(json['anomalyReason']),
      labNote: serializer.fromJson<String?>(json['labNote']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'dateIso': serializer.toJson<String>(dateIso),
      'weather': serializer.toJson<String>(weather),
      'eveningSupervisorDiscount': serializer.toJson<bool>(
        eveningSupervisorDiscount,
      ),
      'isChurchEvent': serializer.toJson<bool>(isChurchEvent),
      'isAnomaly': serializer.toJson<bool>(isAnomaly),
      'anomalyReason': serializer.toJson<String?>(anomalyReason),
      'labNote': serializer.toJson<String?>(labNote),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DailyContext copyWith({
    String? id,
    String? dateIso,
    String? weather,
    bool? eveningSupervisorDiscount,
    bool? isChurchEvent,
    bool? isAnomaly,
    Value<String?> anomalyReason = const Value.absent(),
    Value<String?> labNote = const Value.absent(),
    DateTime? updatedAt,
  }) => DailyContext(
    id: id ?? this.id,
    dateIso: dateIso ?? this.dateIso,
    weather: weather ?? this.weather,
    eveningSupervisorDiscount:
        eveningSupervisorDiscount ?? this.eveningSupervisorDiscount,
    isChurchEvent: isChurchEvent ?? this.isChurchEvent,
    isAnomaly: isAnomaly ?? this.isAnomaly,
    anomalyReason: anomalyReason.present
        ? anomalyReason.value
        : this.anomalyReason,
    labNote: labNote.present ? labNote.value : this.labNote,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DailyContext copyWithCompanion(DailyContextsCompanion data) {
    return DailyContext(
      id: data.id.present ? data.id.value : this.id,
      dateIso: data.dateIso.present ? data.dateIso.value : this.dateIso,
      weather: data.weather.present ? data.weather.value : this.weather,
      eveningSupervisorDiscount: data.eveningSupervisorDiscount.present
          ? data.eveningSupervisorDiscount.value
          : this.eveningSupervisorDiscount,
      isChurchEvent: data.isChurchEvent.present
          ? data.isChurchEvent.value
          : this.isChurchEvent,
      isAnomaly: data.isAnomaly.present ? data.isAnomaly.value : this.isAnomaly,
      anomalyReason: data.anomalyReason.present
          ? data.anomalyReason.value
          : this.anomalyReason,
      labNote: data.labNote.present ? data.labNote.value : this.labNote,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyContext(')
          ..write('id: $id, ')
          ..write('dateIso: $dateIso, ')
          ..write('weather: $weather, ')
          ..write('eveningSupervisorDiscount: $eveningSupervisorDiscount, ')
          ..write('isChurchEvent: $isChurchEvent, ')
          ..write('isAnomaly: $isAnomaly, ')
          ..write('anomalyReason: $anomalyReason, ')
          ..write('labNote: $labNote, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    dateIso,
    weather,
    eveningSupervisorDiscount,
    isChurchEvent,
    isAnomaly,
    anomalyReason,
    labNote,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyContext &&
          other.id == this.id &&
          other.dateIso == this.dateIso &&
          other.weather == this.weather &&
          other.eveningSupervisorDiscount == this.eveningSupervisorDiscount &&
          other.isChurchEvent == this.isChurchEvent &&
          other.isAnomaly == this.isAnomaly &&
          other.anomalyReason == this.anomalyReason &&
          other.labNote == this.labNote &&
          other.updatedAt == this.updatedAt);
}

class DailyContextsCompanion extends UpdateCompanion<DailyContext> {
  final Value<String> id;
  final Value<String> dateIso;
  final Value<String> weather;
  final Value<bool> eveningSupervisorDiscount;
  final Value<bool> isChurchEvent;
  final Value<bool> isAnomaly;
  final Value<String?> anomalyReason;
  final Value<String?> labNote;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DailyContextsCompanion({
    this.id = const Value.absent(),
    this.dateIso = const Value.absent(),
    this.weather = const Value.absent(),
    this.eveningSupervisorDiscount = const Value.absent(),
    this.isChurchEvent = const Value.absent(),
    this.isAnomaly = const Value.absent(),
    this.anomalyReason = const Value.absent(),
    this.labNote = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyContextsCompanion.insert({
    required String id,
    required String dateIso,
    this.weather = const Value.absent(),
    this.eveningSupervisorDiscount = const Value.absent(),
    this.isChurchEvent = const Value.absent(),
    this.isAnomaly = const Value.absent(),
    this.anomalyReason = const Value.absent(),
    this.labNote = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       dateIso = Value(dateIso);
  static Insertable<DailyContext> custom({
    Expression<String>? id,
    Expression<String>? dateIso,
    Expression<String>? weather,
    Expression<bool>? eveningSupervisorDiscount,
    Expression<bool>? isChurchEvent,
    Expression<bool>? isAnomaly,
    Expression<String>? anomalyReason,
    Expression<String>? labNote,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dateIso != null) 'date_iso': dateIso,
      if (weather != null) 'weather': weather,
      if (eveningSupervisorDiscount != null)
        'evening_supervisor_discount': eveningSupervisorDiscount,
      if (isChurchEvent != null) 'is_church_event': isChurchEvent,
      if (isAnomaly != null) 'is_anomaly': isAnomaly,
      if (anomalyReason != null) 'anomaly_reason': anomalyReason,
      if (labNote != null) 'lab_note': labNote,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyContextsCompanion copyWith({
    Value<String>? id,
    Value<String>? dateIso,
    Value<String>? weather,
    Value<bool>? eveningSupervisorDiscount,
    Value<bool>? isChurchEvent,
    Value<bool>? isAnomaly,
    Value<String?>? anomalyReason,
    Value<String?>? labNote,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DailyContextsCompanion(
      id: id ?? this.id,
      dateIso: dateIso ?? this.dateIso,
      weather: weather ?? this.weather,
      eveningSupervisorDiscount:
          eveningSupervisorDiscount ?? this.eveningSupervisorDiscount,
      isChurchEvent: isChurchEvent ?? this.isChurchEvent,
      isAnomaly: isAnomaly ?? this.isAnomaly,
      anomalyReason: anomalyReason ?? this.anomalyReason,
      labNote: labNote ?? this.labNote,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (dateIso.present) {
      map['date_iso'] = Variable<String>(dateIso.value);
    }
    if (weather.present) {
      map['weather'] = Variable<String>(weather.value);
    }
    if (eveningSupervisorDiscount.present) {
      map['evening_supervisor_discount'] = Variable<bool>(
        eveningSupervisorDiscount.value,
      );
    }
    if (isChurchEvent.present) {
      map['is_church_event'] = Variable<bool>(isChurchEvent.value);
    }
    if (isAnomaly.present) {
      map['is_anomaly'] = Variable<bool>(isAnomaly.value);
    }
    if (anomalyReason.present) {
      map['anomaly_reason'] = Variable<String>(anomalyReason.value);
    }
    if (labNote.present) {
      map['lab_note'] = Variable<String>(labNote.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyContextsCompanion(')
          ..write('id: $id, ')
          ..write('dateIso: $dateIso, ')
          ..write('weather: $weather, ')
          ..write('eveningSupervisorDiscount: $eveningSupervisorDiscount, ')
          ..write('isChurchEvent: $isChurchEvent, ')
          ..write('isAnomaly: $isAnomaly, ')
          ..write('anomalyReason: $anomalyReason, ')
          ..write('labNote: $labNote, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IndustrialPerdaEntriesTable extends IndustrialPerdaEntries
    with TableInfo<$IndustrialPerdaEntriesTable, IndustrialPerdaEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndustrialPerdaEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _catalogIdMeta = const VerificationMeta(
    'catalogId',
  );
  @override
  late final GeneratedColumn<String> catalogId = GeneratedColumn<String>(
    'catalog_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _breadBatchIdMeta = const VerificationMeta(
    'breadBatchId',
  );
  @override
  late final GeneratedColumn<String> breadBatchId = GeneratedColumn<String>(
    'bread_batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _causeMeta = const VerificationMeta('cause');
  @override
  late final GeneratedColumn<String> cause = GeneratedColumn<String>(
    'cause',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Vencido na prateleira'),
  );
  static const VerificationMeta _expiryDateMeta = const VerificationMeta(
    'expiryDate',
  );
  @override
  late final GeneratedColumn<String> expiryDate = GeneratedColumn<String>(
    'expiry_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loggedDateMeta = const VerificationMeta(
    'loggedDate',
  );
  @override
  late final GeneratedColumn<String> loggedDate = GeneratedColumn<String>(
    'logged_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    catalogId,
    breadBatchId,
    barcode,
    name,
    brand,
    quantity,
    cause,
    expiryDate,
    loggedDate,
    notes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'industrial_perda_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndustrialPerdaEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('catalog_id')) {
      context.handle(
        _catalogIdMeta,
        catalogId.isAcceptableOrUnknown(data['catalog_id']!, _catalogIdMeta),
      );
    }
    if (data.containsKey('bread_batch_id')) {
      context.handle(
        _breadBatchIdMeta,
        breadBatchId.isAcceptableOrUnknown(
          data['bread_batch_id']!,
          _breadBatchIdMeta,
        ),
      );
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('cause')) {
      context.handle(
        _causeMeta,
        cause.isAcceptableOrUnknown(data['cause']!, _causeMeta),
      );
    }
    if (data.containsKey('expiry_date')) {
      context.handle(
        _expiryDateMeta,
        expiryDate.isAcceptableOrUnknown(data['expiry_date']!, _expiryDateMeta),
      );
    }
    if (data.containsKey('logged_date')) {
      context.handle(
        _loggedDateMeta,
        loggedDate.isAcceptableOrUnknown(data['logged_date']!, _loggedDateMeta),
      );
    } else if (isInserting) {
      context.missing(_loggedDateMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IndustrialPerdaEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndustrialPerdaEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      catalogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalog_id'],
      ),
      breadBatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bread_batch_id'],
      ),
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity'],
      )!,
      cause: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cause'],
      )!,
      expiryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_date'],
      ),
      loggedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logged_date'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $IndustrialPerdaEntriesTable createAlias(String alias) {
    return $IndustrialPerdaEntriesTable(attachedDatabase, alias);
  }
}

class IndustrialPerdaEntry extends DataClass
    implements Insertable<IndustrialPerdaEntry> {
  final String id;
  final String? catalogId;
  final String? breadBatchId;
  final String barcode;
  final String name;
  final String brand;
  final int quantity;
  final String cause;
  final String? expiryDate;
  final String loggedDate;
  final String? notes;
  final DateTime updatedAt;
  const IndustrialPerdaEntry({
    required this.id,
    this.catalogId,
    this.breadBatchId,
    required this.barcode,
    required this.name,
    required this.brand,
    required this.quantity,
    required this.cause,
    this.expiryDate,
    required this.loggedDate,
    this.notes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || catalogId != null) {
      map['catalog_id'] = Variable<String>(catalogId);
    }
    if (!nullToAbsent || breadBatchId != null) {
      map['bread_batch_id'] = Variable<String>(breadBatchId);
    }
    map['barcode'] = Variable<String>(barcode);
    map['name'] = Variable<String>(name);
    map['brand'] = Variable<String>(brand);
    map['quantity'] = Variable<int>(quantity);
    map['cause'] = Variable<String>(cause);
    if (!nullToAbsent || expiryDate != null) {
      map['expiry_date'] = Variable<String>(expiryDate);
    }
    map['logged_date'] = Variable<String>(loggedDate);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  IndustrialPerdaEntriesCompanion toCompanion(bool nullToAbsent) {
    return IndustrialPerdaEntriesCompanion(
      id: Value(id),
      catalogId: catalogId == null && nullToAbsent
          ? const Value.absent()
          : Value(catalogId),
      breadBatchId: breadBatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(breadBatchId),
      barcode: Value(barcode),
      name: Value(name),
      brand: Value(brand),
      quantity: Value(quantity),
      cause: Value(cause),
      expiryDate: expiryDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryDate),
      loggedDate: Value(loggedDate),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      updatedAt: Value(updatedAt),
    );
  }

  factory IndustrialPerdaEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndustrialPerdaEntry(
      id: serializer.fromJson<String>(json['id']),
      catalogId: serializer.fromJson<String?>(json['catalogId']),
      breadBatchId: serializer.fromJson<String?>(json['breadBatchId']),
      barcode: serializer.fromJson<String>(json['barcode']),
      name: serializer.fromJson<String>(json['name']),
      brand: serializer.fromJson<String>(json['brand']),
      quantity: serializer.fromJson<int>(json['quantity']),
      cause: serializer.fromJson<String>(json['cause']),
      expiryDate: serializer.fromJson<String?>(json['expiryDate']),
      loggedDate: serializer.fromJson<String>(json['loggedDate']),
      notes: serializer.fromJson<String?>(json['notes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'catalogId': serializer.toJson<String?>(catalogId),
      'breadBatchId': serializer.toJson<String?>(breadBatchId),
      'barcode': serializer.toJson<String>(barcode),
      'name': serializer.toJson<String>(name),
      'brand': serializer.toJson<String>(brand),
      'quantity': serializer.toJson<int>(quantity),
      'cause': serializer.toJson<String>(cause),
      'expiryDate': serializer.toJson<String?>(expiryDate),
      'loggedDate': serializer.toJson<String>(loggedDate),
      'notes': serializer.toJson<String?>(notes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  IndustrialPerdaEntry copyWith({
    String? id,
    Value<String?> catalogId = const Value.absent(),
    Value<String?> breadBatchId = const Value.absent(),
    String? barcode,
    String? name,
    String? brand,
    int? quantity,
    String? cause,
    Value<String?> expiryDate = const Value.absent(),
    String? loggedDate,
    Value<String?> notes = const Value.absent(),
    DateTime? updatedAt,
  }) => IndustrialPerdaEntry(
    id: id ?? this.id,
    catalogId: catalogId.present ? catalogId.value : this.catalogId,
    breadBatchId: breadBatchId.present ? breadBatchId.value : this.breadBatchId,
    barcode: barcode ?? this.barcode,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    quantity: quantity ?? this.quantity,
    cause: cause ?? this.cause,
    expiryDate: expiryDate.present ? expiryDate.value : this.expiryDate,
    loggedDate: loggedDate ?? this.loggedDate,
    notes: notes.present ? notes.value : this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  IndustrialPerdaEntry copyWithCompanion(IndustrialPerdaEntriesCompanion data) {
    return IndustrialPerdaEntry(
      id: data.id.present ? data.id.value : this.id,
      catalogId: data.catalogId.present ? data.catalogId.value : this.catalogId,
      breadBatchId: data.breadBatchId.present
          ? data.breadBatchId.value
          : this.breadBatchId,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      cause: data.cause.present ? data.cause.value : this.cause,
      expiryDate: data.expiryDate.present
          ? data.expiryDate.value
          : this.expiryDate,
      loggedDate: data.loggedDate.present
          ? data.loggedDate.value
          : this.loggedDate,
      notes: data.notes.present ? data.notes.value : this.notes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndustrialPerdaEntry(')
          ..write('id: $id, ')
          ..write('catalogId: $catalogId, ')
          ..write('breadBatchId: $breadBatchId, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('quantity: $quantity, ')
          ..write('cause: $cause, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    catalogId,
    breadBatchId,
    barcode,
    name,
    brand,
    quantity,
    cause,
    expiryDate,
    loggedDate,
    notes,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndustrialPerdaEntry &&
          other.id == this.id &&
          other.catalogId == this.catalogId &&
          other.breadBatchId == this.breadBatchId &&
          other.barcode == this.barcode &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.quantity == this.quantity &&
          other.cause == this.cause &&
          other.expiryDate == this.expiryDate &&
          other.loggedDate == this.loggedDate &&
          other.notes == this.notes &&
          other.updatedAt == this.updatedAt);
}

class IndustrialPerdaEntriesCompanion
    extends UpdateCompanion<IndustrialPerdaEntry> {
  final Value<String> id;
  final Value<String?> catalogId;
  final Value<String?> breadBatchId;
  final Value<String> barcode;
  final Value<String> name;
  final Value<String> brand;
  final Value<int> quantity;
  final Value<String> cause;
  final Value<String?> expiryDate;
  final Value<String> loggedDate;
  final Value<String?> notes;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const IndustrialPerdaEntriesCompanion({
    this.id = const Value.absent(),
    this.catalogId = const Value.absent(),
    this.breadBatchId = const Value.absent(),
    this.barcode = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.quantity = const Value.absent(),
    this.cause = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.loggedDate = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndustrialPerdaEntriesCompanion.insert({
    required String id,
    this.catalogId = const Value.absent(),
    this.breadBatchId = const Value.absent(),
    this.barcode = const Value.absent(),
    required String name,
    this.brand = const Value.absent(),
    required int quantity,
    this.cause = const Value.absent(),
    this.expiryDate = const Value.absent(),
    required String loggedDate,
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       quantity = Value(quantity),
       loggedDate = Value(loggedDate);
  static Insertable<IndustrialPerdaEntry> custom({
    Expression<String>? id,
    Expression<String>? catalogId,
    Expression<String>? breadBatchId,
    Expression<String>? barcode,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<int>? quantity,
    Expression<String>? cause,
    Expression<String>? expiryDate,
    Expression<String>? loggedDate,
    Expression<String>? notes,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (catalogId != null) 'catalog_id': catalogId,
      if (breadBatchId != null) 'bread_batch_id': breadBatchId,
      if (barcode != null) 'barcode': barcode,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (quantity != null) 'quantity': quantity,
      if (cause != null) 'cause': cause,
      if (expiryDate != null) 'expiry_date': expiryDate,
      if (loggedDate != null) 'logged_date': loggedDate,
      if (notes != null) 'notes': notes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndustrialPerdaEntriesCompanion copyWith({
    Value<String>? id,
    Value<String?>? catalogId,
    Value<String?>? breadBatchId,
    Value<String>? barcode,
    Value<String>? name,
    Value<String>? brand,
    Value<int>? quantity,
    Value<String>? cause,
    Value<String?>? expiryDate,
    Value<String>? loggedDate,
    Value<String?>? notes,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return IndustrialPerdaEntriesCompanion(
      id: id ?? this.id,
      catalogId: catalogId ?? this.catalogId,
      breadBatchId: breadBatchId ?? this.breadBatchId,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      quantity: quantity ?? this.quantity,
      cause: cause ?? this.cause,
      expiryDate: expiryDate ?? this.expiryDate,
      loggedDate: loggedDate ?? this.loggedDate,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (catalogId.present) {
      map['catalog_id'] = Variable<String>(catalogId.value);
    }
    if (breadBatchId.present) {
      map['bread_batch_id'] = Variable<String>(breadBatchId.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (cause.present) {
      map['cause'] = Variable<String>(cause.value);
    }
    if (expiryDate.present) {
      map['expiry_date'] = Variable<String>(expiryDate.value);
    }
    if (loggedDate.present) {
      map['logged_date'] = Variable<String>(loggedDate.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndustrialPerdaEntriesCompanion(')
          ..write('id: $id, ')
          ..write('catalogId: $catalogId, ')
          ..write('breadBatchId: $breadBatchId, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('quantity: $quantity, ')
          ..write('cause: $cause, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InventoryAuditsTable extends InventoryAudits
    with TableInfo<$InventoryAuditsTable, InventoryAudit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryAuditsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _auditDateMeta = const VerificationMeta(
    'auditDate',
  );
  @override
  late final GeneratedColumn<String> auditDate = GeneratedColumn<String>(
    'audit_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemTypeMeta = const VerificationMeta(
    'itemType',
  );
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
    'item_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemNameMeta = const VerificationMeta(
    'itemName',
  );
  @override
  late final GeneratedColumn<String> itemName = GeneratedColumn<String>(
    'item_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previousQtyMeta = const VerificationMeta(
    'previousQty',
  );
  @override
  late final GeneratedColumn<double> previousQty = GeneratedColumn<double>(
    'previous_qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countedQtyMeta = const VerificationMeta(
    'countedQty',
  );
  @override
  late final GeneratedColumn<double> countedQty = GeneratedColumn<double>(
    'counted_qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _differenceQtyMeta = const VerificationMeta(
    'differenceQty',
  );
  @override
  late final GeneratedColumn<double> differenceQty = GeneratedColumn<double>(
    'difference_qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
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
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    auditDate,
    itemType,
    itemId,
    itemName,
    previousQty,
    countedQty,
    differenceQty,
    notes,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_audits';
  @override
  VerificationContext validateIntegrity(
    Insertable<InventoryAudit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('audit_date')) {
      context.handle(
        _auditDateMeta,
        auditDate.isAcceptableOrUnknown(data['audit_date']!, _auditDateMeta),
      );
    } else if (isInserting) {
      context.missing(_auditDateMeta);
    }
    if (data.containsKey('item_type')) {
      context.handle(
        _itemTypeMeta,
        itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('item_name')) {
      context.handle(
        _itemNameMeta,
        itemName.isAcceptableOrUnknown(data['item_name']!, _itemNameMeta),
      );
    } else if (isInserting) {
      context.missing(_itemNameMeta);
    }
    if (data.containsKey('previous_qty')) {
      context.handle(
        _previousQtyMeta,
        previousQty.isAcceptableOrUnknown(
          data['previous_qty']!,
          _previousQtyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_previousQtyMeta);
    }
    if (data.containsKey('counted_qty')) {
      context.handle(
        _countedQtyMeta,
        countedQty.isAcceptableOrUnknown(data['counted_qty']!, _countedQtyMeta),
      );
    } else if (isInserting) {
      context.missing(_countedQtyMeta);
    }
    if (data.containsKey('difference_qty')) {
      context.handle(
        _differenceQtyMeta,
        differenceQty.isAcceptableOrUnknown(
          data['difference_qty']!,
          _differenceQtyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_differenceQtyMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InventoryAudit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryAudit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      auditDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audit_date'],
      )!,
      itemType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      itemName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_name'],
      )!,
      previousQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}previous_qty'],
      )!,
      countedQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}counted_qty'],
      )!,
      differenceQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}difference_qty'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $InventoryAuditsTable createAlias(String alias) {
    return $InventoryAuditsTable(attachedDatabase, alias);
  }
}

class InventoryAudit extends DataClass implements Insertable<InventoryAudit> {
  final String id;
  final String auditDate;
  final String itemType;
  final String itemId;
  final String itemName;
  final double previousQty;
  final double countedQty;
  final double differenceQty;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  const InventoryAudit({
    required this.id,
    required this.auditDate,
    required this.itemType,
    required this.itemId,
    required this.itemName,
    required this.previousQty,
    required this.countedQty,
    required this.differenceQty,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['audit_date'] = Variable<String>(auditDate);
    map['item_type'] = Variable<String>(itemType);
    map['item_id'] = Variable<String>(itemId);
    map['item_name'] = Variable<String>(itemName);
    map['previous_qty'] = Variable<double>(previousQty);
    map['counted_qty'] = Variable<double>(countedQty);
    map['difference_qty'] = Variable<double>(differenceQty);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  InventoryAuditsCompanion toCompanion(bool nullToAbsent) {
    return InventoryAuditsCompanion(
      id: Value(id),
      auditDate: Value(auditDate),
      itemType: Value(itemType),
      itemId: Value(itemId),
      itemName: Value(itemName),
      previousQty: Value(previousQty),
      countedQty: Value(countedQty),
      differenceQty: Value(differenceQty),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory InventoryAudit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryAudit(
      id: serializer.fromJson<String>(json['id']),
      auditDate: serializer.fromJson<String>(json['auditDate']),
      itemType: serializer.fromJson<String>(json['itemType']),
      itemId: serializer.fromJson<String>(json['itemId']),
      itemName: serializer.fromJson<String>(json['itemName']),
      previousQty: serializer.fromJson<double>(json['previousQty']),
      countedQty: serializer.fromJson<double>(json['countedQty']),
      differenceQty: serializer.fromJson<double>(json['differenceQty']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'auditDate': serializer.toJson<String>(auditDate),
      'itemType': serializer.toJson<String>(itemType),
      'itemId': serializer.toJson<String>(itemId),
      'itemName': serializer.toJson<String>(itemName),
      'previousQty': serializer.toJson<double>(previousQty),
      'countedQty': serializer.toJson<double>(countedQty),
      'differenceQty': serializer.toJson<double>(differenceQty),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  InventoryAudit copyWith({
    String? id,
    String? auditDate,
    String? itemType,
    String? itemId,
    String? itemName,
    double? previousQty,
    double? countedQty,
    double? differenceQty,
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => InventoryAudit(
    id: id ?? this.id,
    auditDate: auditDate ?? this.auditDate,
    itemType: itemType ?? this.itemType,
    itemId: itemId ?? this.itemId,
    itemName: itemName ?? this.itemName,
    previousQty: previousQty ?? this.previousQty,
    countedQty: countedQty ?? this.countedQty,
    differenceQty: differenceQty ?? this.differenceQty,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  InventoryAudit copyWithCompanion(InventoryAuditsCompanion data) {
    return InventoryAudit(
      id: data.id.present ? data.id.value : this.id,
      auditDate: data.auditDate.present ? data.auditDate.value : this.auditDate,
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      itemName: data.itemName.present ? data.itemName.value : this.itemName,
      previousQty: data.previousQty.present
          ? data.previousQty.value
          : this.previousQty,
      countedQty: data.countedQty.present
          ? data.countedQty.value
          : this.countedQty,
      differenceQty: data.differenceQty.present
          ? data.differenceQty.value
          : this.differenceQty,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryAudit(')
          ..write('id: $id, ')
          ..write('auditDate: $auditDate, ')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('itemName: $itemName, ')
          ..write('previousQty: $previousQty, ')
          ..write('countedQty: $countedQty, ')
          ..write('differenceQty: $differenceQty, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    auditDate,
    itemType,
    itemId,
    itemName,
    previousQty,
    countedQty,
    differenceQty,
    notes,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryAudit &&
          other.id == this.id &&
          other.auditDate == this.auditDate &&
          other.itemType == this.itemType &&
          other.itemId == this.itemId &&
          other.itemName == this.itemName &&
          other.previousQty == this.previousQty &&
          other.countedQty == this.countedQty &&
          other.differenceQty == this.differenceQty &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class InventoryAuditsCompanion extends UpdateCompanion<InventoryAudit> {
  final Value<String> id;
  final Value<String> auditDate;
  final Value<String> itemType;
  final Value<String> itemId;
  final Value<String> itemName;
  final Value<double> previousQty;
  final Value<double> countedQty;
  final Value<double> differenceQty;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const InventoryAuditsCompanion({
    this.id = const Value.absent(),
    this.auditDate = const Value.absent(),
    this.itemType = const Value.absent(),
    this.itemId = const Value.absent(),
    this.itemName = const Value.absent(),
    this.previousQty = const Value.absent(),
    this.countedQty = const Value.absent(),
    this.differenceQty = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoryAuditsCompanion.insert({
    required String id,
    required String auditDate,
    required String itemType,
    required String itemId,
    required String itemName,
    required double previousQty,
    required double countedQty,
    required double differenceQty,
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       auditDate = Value(auditDate),
       itemType = Value(itemType),
       itemId = Value(itemId),
       itemName = Value(itemName),
       previousQty = Value(previousQty),
       countedQty = Value(countedQty),
       differenceQty = Value(differenceQty);
  static Insertable<InventoryAudit> custom({
    Expression<String>? id,
    Expression<String>? auditDate,
    Expression<String>? itemType,
    Expression<String>? itemId,
    Expression<String>? itemName,
    Expression<double>? previousQty,
    Expression<double>? countedQty,
    Expression<double>? differenceQty,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (auditDate != null) 'audit_date': auditDate,
      if (itemType != null) 'item_type': itemType,
      if (itemId != null) 'item_id': itemId,
      if (itemName != null) 'item_name': itemName,
      if (previousQty != null) 'previous_qty': previousQty,
      if (countedQty != null) 'counted_qty': countedQty,
      if (differenceQty != null) 'difference_qty': differenceQty,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoryAuditsCompanion copyWith({
    Value<String>? id,
    Value<String>? auditDate,
    Value<String>? itemType,
    Value<String>? itemId,
    Value<String>? itemName,
    Value<double>? previousQty,
    Value<double>? countedQty,
    Value<double>? differenceQty,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return InventoryAuditsCompanion(
      id: id ?? this.id,
      auditDate: auditDate ?? this.auditDate,
      itemType: itemType ?? this.itemType,
      itemId: itemId ?? this.itemId,
      itemName: itemName ?? this.itemName,
      previousQty: previousQty ?? this.previousQty,
      countedQty: countedQty ?? this.countedQty,
      differenceQty: differenceQty ?? this.differenceQty,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (auditDate.present) {
      map['audit_date'] = Variable<String>(auditDate.value);
    }
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (itemName.present) {
      map['item_name'] = Variable<String>(itemName.value);
    }
    if (previousQty.present) {
      map['previous_qty'] = Variable<double>(previousQty.value);
    }
    if (countedQty.present) {
      map['counted_qty'] = Variable<double>(countedQty.value);
    }
    if (differenceQty.present) {
      map['difference_qty'] = Variable<double>(differenceQty.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryAuditsCompanion(')
          ..write('id: $id, ')
          ..write('auditDate: $auditDate, ')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('itemName: $itemName, ')
          ..write('previousQty: $previousQty, ')
          ..write('countedQty: $countedQty, ')
          ..write('differenceQty: $differenceQty, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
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
  final DateTime updatedAt;
  const AppSetting({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AppSetting copyWith({String? key, String? value, DateTime? updatedAt}) =>
      AppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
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
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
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
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FreezerBagConsumptionLogsTable extends FreezerBagConsumptionLogs
    with TableInfo<$FreezerBagConsumptionLogsTable, FreezerBagConsumptionLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FreezerBagConsumptionLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _sourceFreezerMeta = const VerificationMeta(
    'sourceFreezer',
  );
  @override
  late final GeneratedColumn<String> sourceFreezer = GeneratedColumn<String>(
    'source_freezer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('padaria'),
  );
  static const VerificationMeta _bagsConsumedMeta = const VerificationMeta(
    'bagsConsumed',
  );
  @override
  late final GeneratedColumn<int> bagsConsumed = GeneratedColumn<int>(
    'bags_consumed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('abrir_pacote'),
  );
  static const VerificationMeta _consumedDateMeta = const VerificationMeta(
    'consumedDate',
  );
  @override
  late final GeneratedColumn<String> consumedDate = GeneratedColumn<String>(
    'consumed_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openPackageIdMeta = const VerificationMeta(
    'openPackageId',
  );
  @override
  late final GeneratedColumn<String> openPackageId = GeneratedColumn<String>(
    'open_package_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cdReceiptIdMeta = const VerificationMeta(
    'cdReceiptId',
  );
  @override
  late final GeneratedColumn<String> cdReceiptId = GeneratedColumn<String>(
    'cd_receipt_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    sourceFreezer,
    bagsConsumed,
    reason,
    consumedDate,
    openPackageId,
    cdReceiptId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'freezer_bag_consumption_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<FreezerBagConsumptionLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('source_freezer')) {
      context.handle(
        _sourceFreezerMeta,
        sourceFreezer.isAcceptableOrUnknown(
          data['source_freezer']!,
          _sourceFreezerMeta,
        ),
      );
    }
    if (data.containsKey('bags_consumed')) {
      context.handle(
        _bagsConsumedMeta,
        bagsConsumed.isAcceptableOrUnknown(
          data['bags_consumed']!,
          _bagsConsumedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bagsConsumedMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('consumed_date')) {
      context.handle(
        _consumedDateMeta,
        consumedDate.isAcceptableOrUnknown(
          data['consumed_date']!,
          _consumedDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_consumedDateMeta);
    }
    if (data.containsKey('open_package_id')) {
      context.handle(
        _openPackageIdMeta,
        openPackageId.isAcceptableOrUnknown(
          data['open_package_id']!,
          _openPackageIdMeta,
        ),
      );
    }
    if (data.containsKey('cd_receipt_id')) {
      context.handle(
        _cdReceiptIdMeta,
        cdReceiptId.isAcceptableOrUnknown(
          data['cd_receipt_id']!,
          _cdReceiptIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FreezerBagConsumptionLog map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FreezerBagConsumptionLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      sourceFreezer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_freezer'],
      )!,
      bagsConsumed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bags_consumed'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      consumedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}consumed_date'],
      )!,
      openPackageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}open_package_id'],
      ),
      cdReceiptId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cd_receipt_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FreezerBagConsumptionLogsTable createAlias(String alias) {
    return $FreezerBagConsumptionLogsTable(attachedDatabase, alias);
  }
}

class FreezerBagConsumptionLog extends DataClass
    implements Insertable<FreezerBagConsumptionLog> {
  final String id;
  final String productId;
  final String sourceFreezer;
  final int bagsConsumed;
  final String reason;
  final String consumedDate;
  final String? openPackageId;
  final String? cdReceiptId;
  final DateTime createdAt;
  final DateTime updatedAt;
  const FreezerBagConsumptionLog({
    required this.id,
    required this.productId,
    required this.sourceFreezer,
    required this.bagsConsumed,
    required this.reason,
    required this.consumedDate,
    this.openPackageId,
    this.cdReceiptId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['source_freezer'] = Variable<String>(sourceFreezer);
    map['bags_consumed'] = Variable<int>(bagsConsumed);
    map['reason'] = Variable<String>(reason);
    map['consumed_date'] = Variable<String>(consumedDate);
    if (!nullToAbsent || openPackageId != null) {
      map['open_package_id'] = Variable<String>(openPackageId);
    }
    if (!nullToAbsent || cdReceiptId != null) {
      map['cd_receipt_id'] = Variable<String>(cdReceiptId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FreezerBagConsumptionLogsCompanion toCompanion(bool nullToAbsent) {
    return FreezerBagConsumptionLogsCompanion(
      id: Value(id),
      productId: Value(productId),
      sourceFreezer: Value(sourceFreezer),
      bagsConsumed: Value(bagsConsumed),
      reason: Value(reason),
      consumedDate: Value(consumedDate),
      openPackageId: openPackageId == null && nullToAbsent
          ? const Value.absent()
          : Value(openPackageId),
      cdReceiptId: cdReceiptId == null && nullToAbsent
          ? const Value.absent()
          : Value(cdReceiptId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory FreezerBagConsumptionLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FreezerBagConsumptionLog(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      sourceFreezer: serializer.fromJson<String>(json['sourceFreezer']),
      bagsConsumed: serializer.fromJson<int>(json['bagsConsumed']),
      reason: serializer.fromJson<String>(json['reason']),
      consumedDate: serializer.fromJson<String>(json['consumedDate']),
      openPackageId: serializer.fromJson<String?>(json['openPackageId']),
      cdReceiptId: serializer.fromJson<String?>(json['cdReceiptId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'sourceFreezer': serializer.toJson<String>(sourceFreezer),
      'bagsConsumed': serializer.toJson<int>(bagsConsumed),
      'reason': serializer.toJson<String>(reason),
      'consumedDate': serializer.toJson<String>(consumedDate),
      'openPackageId': serializer.toJson<String?>(openPackageId),
      'cdReceiptId': serializer.toJson<String?>(cdReceiptId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FreezerBagConsumptionLog copyWith({
    String? id,
    String? productId,
    String? sourceFreezer,
    int? bagsConsumed,
    String? reason,
    String? consumedDate,
    Value<String?> openPackageId = const Value.absent(),
    Value<String?> cdReceiptId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => FreezerBagConsumptionLog(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    sourceFreezer: sourceFreezer ?? this.sourceFreezer,
    bagsConsumed: bagsConsumed ?? this.bagsConsumed,
    reason: reason ?? this.reason,
    consumedDate: consumedDate ?? this.consumedDate,
    openPackageId: openPackageId.present
        ? openPackageId.value
        : this.openPackageId,
    cdReceiptId: cdReceiptId.present ? cdReceiptId.value : this.cdReceiptId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  FreezerBagConsumptionLog copyWithCompanion(
    FreezerBagConsumptionLogsCompanion data,
  ) {
    return FreezerBagConsumptionLog(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      sourceFreezer: data.sourceFreezer.present
          ? data.sourceFreezer.value
          : this.sourceFreezer,
      bagsConsumed: data.bagsConsumed.present
          ? data.bagsConsumed.value
          : this.bagsConsumed,
      reason: data.reason.present ? data.reason.value : this.reason,
      consumedDate: data.consumedDate.present
          ? data.consumedDate.value
          : this.consumedDate,
      openPackageId: data.openPackageId.present
          ? data.openPackageId.value
          : this.openPackageId,
      cdReceiptId: data.cdReceiptId.present
          ? data.cdReceiptId.value
          : this.cdReceiptId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FreezerBagConsumptionLog(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('sourceFreezer: $sourceFreezer, ')
          ..write('bagsConsumed: $bagsConsumed, ')
          ..write('reason: $reason, ')
          ..write('consumedDate: $consumedDate, ')
          ..write('openPackageId: $openPackageId, ')
          ..write('cdReceiptId: $cdReceiptId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    sourceFreezer,
    bagsConsumed,
    reason,
    consumedDate,
    openPackageId,
    cdReceiptId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FreezerBagConsumptionLog &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.sourceFreezer == this.sourceFreezer &&
          other.bagsConsumed == this.bagsConsumed &&
          other.reason == this.reason &&
          other.consumedDate == this.consumedDate &&
          other.openPackageId == this.openPackageId &&
          other.cdReceiptId == this.cdReceiptId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class FreezerBagConsumptionLogsCompanion
    extends UpdateCompanion<FreezerBagConsumptionLog> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String> sourceFreezer;
  final Value<int> bagsConsumed;
  final Value<String> reason;
  final Value<String> consumedDate;
  final Value<String?> openPackageId;
  final Value<String?> cdReceiptId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FreezerBagConsumptionLogsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.sourceFreezer = const Value.absent(),
    this.bagsConsumed = const Value.absent(),
    this.reason = const Value.absent(),
    this.consumedDate = const Value.absent(),
    this.openPackageId = const Value.absent(),
    this.cdReceiptId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FreezerBagConsumptionLogsCompanion.insert({
    required String id,
    required String productId,
    this.sourceFreezer = const Value.absent(),
    required int bagsConsumed,
    this.reason = const Value.absent(),
    required String consumedDate,
    this.openPackageId = const Value.absent(),
    this.cdReceiptId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       bagsConsumed = Value(bagsConsumed),
       consumedDate = Value(consumedDate);
  static Insertable<FreezerBagConsumptionLog> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? sourceFreezer,
    Expression<int>? bagsConsumed,
    Expression<String>? reason,
    Expression<String>? consumedDate,
    Expression<String>? openPackageId,
    Expression<String>? cdReceiptId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (sourceFreezer != null) 'source_freezer': sourceFreezer,
      if (bagsConsumed != null) 'bags_consumed': bagsConsumed,
      if (reason != null) 'reason': reason,
      if (consumedDate != null) 'consumed_date': consumedDate,
      if (openPackageId != null) 'open_package_id': openPackageId,
      if (cdReceiptId != null) 'cd_receipt_id': cdReceiptId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FreezerBagConsumptionLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String>? sourceFreezer,
    Value<int>? bagsConsumed,
    Value<String>? reason,
    Value<String>? consumedDate,
    Value<String?>? openPackageId,
    Value<String?>? cdReceiptId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return FreezerBagConsumptionLogsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      sourceFreezer: sourceFreezer ?? this.sourceFreezer,
      bagsConsumed: bagsConsumed ?? this.bagsConsumed,
      reason: reason ?? this.reason,
      consumedDate: consumedDate ?? this.consumedDate,
      openPackageId: openPackageId ?? this.openPackageId,
      cdReceiptId: cdReceiptId ?? this.cdReceiptId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (sourceFreezer.present) {
      map['source_freezer'] = Variable<String>(sourceFreezer.value);
    }
    if (bagsConsumed.present) {
      map['bags_consumed'] = Variable<int>(bagsConsumed.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (consumedDate.present) {
      map['consumed_date'] = Variable<String>(consumedDate.value);
    }
    if (openPackageId.present) {
      map['open_package_id'] = Variable<String>(openPackageId.value);
    }
    if (cdReceiptId.present) {
      map['cd_receipt_id'] = Variable<String>(cdReceiptId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FreezerBagConsumptionLogsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('sourceFreezer: $sourceFreezer, ')
          ..write('bagsConsumed: $bagsConsumed, ')
          ..write('reason: $reason, ')
          ..write('consumedDate: $consumedDate, ')
          ..write('openPackageId: $openPackageId, ')
          ..write('cdReceiptId: $cdReceiptId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProductsTable products = $ProductsTable(this);
  late final $CdReceiptsTable cdReceipts = $CdReceiptsTable(this);
  late final $OpenPackagesTable openPackages = $OpenPackagesTable(this);
  late final $ConsumablesTable consumables = $ConsumablesTable(this);
  late final $ConsumableOpenLogsTable consumableOpenLogs =
      $ConsumableOpenLogsTable(this);
  late final $BakingSessionsTable bakingSessions = $BakingSessionsTable(this);
  late final $FornadaEntriesTable fornadaEntries = $FornadaEntriesTable(this);
  late final $PerdaEntriesTable perdaEntries = $PerdaEntriesTable(this);
  late final $IndustrialCatalogTable industrialCatalog =
      $IndustrialCatalogTable(this);
  late final $IndustrialBreadsTable industrialBreads = $IndustrialBreadsTable(
    this,
  );
  late final $CleaningTasksTable cleaningTasks = $CleaningTasksTable(this);
  late final $CleaningLogsTable cleaningLogs = $CleaningLogsTable(this);
  late final $StockAlertsTable stockAlerts = $StockAlertsTable(this);
  late final $DailyContextsTable dailyContexts = $DailyContextsTable(this);
  late final $IndustrialPerdaEntriesTable industrialPerdaEntries =
      $IndustrialPerdaEntriesTable(this);
  late final $InventoryAuditsTable inventoryAudits = $InventoryAuditsTable(
    this,
  );
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $FreezerBagConsumptionLogsTable freezerBagConsumptionLogs =
      $FreezerBagConsumptionLogsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    products,
    cdReceipts,
    openPackages,
    consumables,
    consumableOpenLogs,
    bakingSessions,
    fornadaEntries,
    perdaEntries,
    industrialCatalog,
    industrialBreads,
    cleaningTasks,
    cleaningLogs,
    stockAlerts,
    dailyContexts,
    industrialPerdaEntries,
    inventoryAudits,
    appSettings,
    freezerBagConsumptionLogs,
  ];
}

typedef $$ProductsTableCreateCompanionBuilder =
    ProductsCompanion Function({
      required String id,
      required String scaleCode,
      required String name,
      required String brand,
      required String category,
      Value<String> subCategory,
      Value<String?> postOpenCode,
      Value<int> postOpenValidityDays,
      Value<int> shelfLifeHours,
      Value<int> unitsPerPack,
      required String packagingType,
      Value<double> packagingFraction,
      Value<String?> barcode,
      Value<int?> bagWeightGrams,
      Value<String?> bakingGroup,
      Value<int> thawMinutes,
      Value<int> bakeMinutes,
      Value<int> bakeTempC,
      Value<int> steamCount,
      Value<int> coolingMinutes,
      Value<int> packMinutes,
      Value<int> qtyPadariaFechados,
      Value<int> qtyReservaBranco,
      Value<int> qtyReservaVidro,
      Value<bool> isActive,
      Value<bool> isOutOfStock,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$ProductsTableUpdateCompanionBuilder =
    ProductsCompanion Function({
      Value<String> id,
      Value<String> scaleCode,
      Value<String> name,
      Value<String> brand,
      Value<String> category,
      Value<String> subCategory,
      Value<String?> postOpenCode,
      Value<int> postOpenValidityDays,
      Value<int> shelfLifeHours,
      Value<int> unitsPerPack,
      Value<String> packagingType,
      Value<double> packagingFraction,
      Value<String?> barcode,
      Value<int?> bagWeightGrams,
      Value<String?> bakingGroup,
      Value<int> thawMinutes,
      Value<int> bakeMinutes,
      Value<int> bakeTempC,
      Value<int> steamCount,
      Value<int> coolingMinutes,
      Value<int> packMinutes,
      Value<int> qtyPadariaFechados,
      Value<int> qtyReservaBranco,
      Value<int> qtyReservaVidro,
      Value<bool> isActive,
      Value<bool> isOutOfStock,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ProductsTableReferences
    extends BaseReferences<_$AppDatabase, $ProductsTable, Product> {
  $$ProductsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$CdReceiptsTable, List<CdReceipt>>
  _cdReceiptsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.cdReceipts,
    aliasName: 'products__id__cd_receipts__product_id',
  );

  $$CdReceiptsTableProcessedTableManager get cdReceiptsRefs {
    final manager = $$CdReceiptsTableTableManager(
      $_db,
      $_db.cdReceipts,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_cdReceiptsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$OpenPackagesTable, List<OpenPackage>>
  _openPackagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.openPackages,
    aliasName: 'products__id__open_packages__product_id',
  );

  $$OpenPackagesTableProcessedTableManager get openPackagesRefs {
    final manager = $$OpenPackagesTableTableManager(
      $_db,
      $_db.openPackages,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_openPackagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FornadaEntriesTable, List<FornadaEntry>>
  _fornadaEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.fornadaEntries,
    aliasName: 'products__id__fornada_entries__product_id',
  );

  $$FornadaEntriesTableProcessedTableManager get fornadaEntriesRefs {
    final manager = $$FornadaEntriesTableTableManager(
      $_db,
      $_db.fornadaEntries,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_fornadaEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PerdaEntriesTable, List<PerdaEntry>>
  _perdaEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.perdaEntries,
    aliasName: 'products__id__perda_entries__product_id',
  );

  $$PerdaEntriesTableProcessedTableManager get perdaEntriesRefs {
    final manager = $$PerdaEntriesTableTableManager(
      $_db,
      $_db.perdaEntries,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_perdaEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $FreezerBagConsumptionLogsTable,
    List<FreezerBagConsumptionLog>
  >
  _freezerBagConsumptionLogsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.freezerBagConsumptionLogs,
        aliasName: 'products__id__freezer_bag_consumption_logs__product_id',
      );

  $$FreezerBagConsumptionLogsTableProcessedTableManager
  get freezerBagConsumptionLogsRefs {
    final manager = $$FreezerBagConsumptionLogsTableTableManager(
      $_db,
      $_db.freezerBagConsumptionLogs,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _freezerBagConsumptionLogsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ProductsTableFilterComposer
    extends Composer<_$AppDatabase, $ProductsTable> {
  $$ProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scaleCode => $composableBuilder(
    column: $table.scaleCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subCategory => $composableBuilder(
    column: $table.subCategory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get postOpenCode => $composableBuilder(
    column: $table.postOpenCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get postOpenValidityDays => $composableBuilder(
    column: $table.postOpenValidityDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get shelfLifeHours => $composableBuilder(
    column: $table.shelfLifeHours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitsPerPack => $composableBuilder(
    column: $table.unitsPerPack,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packagingType => $composableBuilder(
    column: $table.packagingType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get packagingFraction => $composableBuilder(
    column: $table.packagingFraction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bagWeightGrams => $composableBuilder(
    column: $table.bagWeightGrams,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bakingGroup => $composableBuilder(
    column: $table.bakingGroup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get thawMinutes => $composableBuilder(
    column: $table.thawMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bakeMinutes => $composableBuilder(
    column: $table.bakeMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bakeTempC => $composableBuilder(
    column: $table.bakeTempC,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get steamCount => $composableBuilder(
    column: $table.steamCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get coolingMinutes => $composableBuilder(
    column: $table.coolingMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get packMinutes => $composableBuilder(
    column: $table.packMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qtyPadariaFechados => $composableBuilder(
    column: $table.qtyPadariaFechados,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qtyReservaBranco => $composableBuilder(
    column: $table.qtyReservaBranco,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qtyReservaVidro => $composableBuilder(
    column: $table.qtyReservaVidro,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOutOfStock => $composableBuilder(
    column: $table.isOutOfStock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> cdReceiptsRefs(
    Expression<bool> Function($$CdReceiptsTableFilterComposer f) f,
  ) {
    final $$CdReceiptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cdReceipts,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CdReceiptsTableFilterComposer(
            $db: $db,
            $table: $db.cdReceipts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> openPackagesRefs(
    Expression<bool> Function($$OpenPackagesTableFilterComposer f) f,
  ) {
    final $$OpenPackagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.openPackages,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OpenPackagesTableFilterComposer(
            $db: $db,
            $table: $db.openPackages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> fornadaEntriesRefs(
    Expression<bool> Function($$FornadaEntriesTableFilterComposer f) f,
  ) {
    final $$FornadaEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fornadaEntries,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FornadaEntriesTableFilterComposer(
            $db: $db,
            $table: $db.fornadaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> perdaEntriesRefs(
    Expression<bool> Function($$PerdaEntriesTableFilterComposer f) f,
  ) {
    final $$PerdaEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.perdaEntries,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PerdaEntriesTableFilterComposer(
            $db: $db,
            $table: $db.perdaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> freezerBagConsumptionLogsRefs(
    Expression<bool> Function($$FreezerBagConsumptionLogsTableFilterComposer f)
    f,
  ) {
    final $$FreezerBagConsumptionLogsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.freezerBagConsumptionLogs,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$FreezerBagConsumptionLogsTableFilterComposer(
                $db: $db,
                $table: $db.freezerBagConsumptionLogs,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ProductsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductsTable> {
  $$ProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scaleCode => $composableBuilder(
    column: $table.scaleCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subCategory => $composableBuilder(
    column: $table.subCategory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get postOpenCode => $composableBuilder(
    column: $table.postOpenCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get postOpenValidityDays => $composableBuilder(
    column: $table.postOpenValidityDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get shelfLifeHours => $composableBuilder(
    column: $table.shelfLifeHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitsPerPack => $composableBuilder(
    column: $table.unitsPerPack,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packagingType => $composableBuilder(
    column: $table.packagingType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get packagingFraction => $composableBuilder(
    column: $table.packagingFraction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bagWeightGrams => $composableBuilder(
    column: $table.bagWeightGrams,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bakingGroup => $composableBuilder(
    column: $table.bakingGroup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get thawMinutes => $composableBuilder(
    column: $table.thawMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bakeMinutes => $composableBuilder(
    column: $table.bakeMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bakeTempC => $composableBuilder(
    column: $table.bakeTempC,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get steamCount => $composableBuilder(
    column: $table.steamCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get coolingMinutes => $composableBuilder(
    column: $table.coolingMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get packMinutes => $composableBuilder(
    column: $table.packMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qtyPadariaFechados => $composableBuilder(
    column: $table.qtyPadariaFechados,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qtyReservaBranco => $composableBuilder(
    column: $table.qtyReservaBranco,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qtyReservaVidro => $composableBuilder(
    column: $table.qtyReservaVidro,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOutOfStock => $composableBuilder(
    column: $table.isOutOfStock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProductsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductsTable> {
  $$ProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get scaleCode =>
      $composableBuilder(column: $table.scaleCode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get subCategory => $composableBuilder(
    column: $table.subCategory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get postOpenCode => $composableBuilder(
    column: $table.postOpenCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get postOpenValidityDays => $composableBuilder(
    column: $table.postOpenValidityDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get shelfLifeHours => $composableBuilder(
    column: $table.shelfLifeHours,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unitsPerPack => $composableBuilder(
    column: $table.unitsPerPack,
    builder: (column) => column,
  );

  GeneratedColumn<String> get packagingType => $composableBuilder(
    column: $table.packagingType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get packagingFraction => $composableBuilder(
    column: $table.packagingFraction,
    builder: (column) => column,
  );

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<int> get bagWeightGrams => $composableBuilder(
    column: $table.bagWeightGrams,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bakingGroup => $composableBuilder(
    column: $table.bakingGroup,
    builder: (column) => column,
  );

  GeneratedColumn<int> get thawMinutes => $composableBuilder(
    column: $table.thawMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bakeMinutes => $composableBuilder(
    column: $table.bakeMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bakeTempC =>
      $composableBuilder(column: $table.bakeTempC, builder: (column) => column);

  GeneratedColumn<int> get steamCount => $composableBuilder(
    column: $table.steamCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get coolingMinutes => $composableBuilder(
    column: $table.coolingMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get packMinutes => $composableBuilder(
    column: $table.packMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get qtyPadariaFechados => $composableBuilder(
    column: $table.qtyPadariaFechados,
    builder: (column) => column,
  );

  GeneratedColumn<int> get qtyReservaBranco => $composableBuilder(
    column: $table.qtyReservaBranco,
    builder: (column) => column,
  );

  GeneratedColumn<int> get qtyReservaVidro => $composableBuilder(
    column: $table.qtyReservaVidro,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<bool> get isOutOfStock => $composableBuilder(
    column: $table.isOutOfStock,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> cdReceiptsRefs<T extends Object>(
    Expression<T> Function($$CdReceiptsTableAnnotationComposer a) f,
  ) {
    final $$CdReceiptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cdReceipts,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CdReceiptsTableAnnotationComposer(
            $db: $db,
            $table: $db.cdReceipts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> openPackagesRefs<T extends Object>(
    Expression<T> Function($$OpenPackagesTableAnnotationComposer a) f,
  ) {
    final $$OpenPackagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.openPackages,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OpenPackagesTableAnnotationComposer(
            $db: $db,
            $table: $db.openPackages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> fornadaEntriesRefs<T extends Object>(
    Expression<T> Function($$FornadaEntriesTableAnnotationComposer a) f,
  ) {
    final $$FornadaEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fornadaEntries,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FornadaEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.fornadaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> perdaEntriesRefs<T extends Object>(
    Expression<T> Function($$PerdaEntriesTableAnnotationComposer a) f,
  ) {
    final $$PerdaEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.perdaEntries,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PerdaEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.perdaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> freezerBagConsumptionLogsRefs<T extends Object>(
    Expression<T> Function($$FreezerBagConsumptionLogsTableAnnotationComposer a)
    f,
  ) {
    final $$FreezerBagConsumptionLogsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.freezerBagConsumptionLogs,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$FreezerBagConsumptionLogsTableAnnotationComposer(
                $db: $db,
                $table: $db.freezerBagConsumptionLogs,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ProductsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductsTable,
          Product,
          $$ProductsTableFilterComposer,
          $$ProductsTableOrderingComposer,
          $$ProductsTableAnnotationComposer,
          $$ProductsTableCreateCompanionBuilder,
          $$ProductsTableUpdateCompanionBuilder,
          (Product, $$ProductsTableReferences),
          Product,
          PrefetchHooks Function({
            bool cdReceiptsRefs,
            bool openPackagesRefs,
            bool fornadaEntriesRefs,
            bool perdaEntriesRefs,
            bool freezerBagConsumptionLogsRefs,
          })
        > {
  $$ProductsTableTableManager(_$AppDatabase db, $ProductsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> scaleCode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> brand = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> subCategory = const Value.absent(),
                Value<String?> postOpenCode = const Value.absent(),
                Value<int> postOpenValidityDays = const Value.absent(),
                Value<int> shelfLifeHours = const Value.absent(),
                Value<int> unitsPerPack = const Value.absent(),
                Value<String> packagingType = const Value.absent(),
                Value<double> packagingFraction = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<int?> bagWeightGrams = const Value.absent(),
                Value<String?> bakingGroup = const Value.absent(),
                Value<int> thawMinutes = const Value.absent(),
                Value<int> bakeMinutes = const Value.absent(),
                Value<int> bakeTempC = const Value.absent(),
                Value<int> steamCount = const Value.absent(),
                Value<int> coolingMinutes = const Value.absent(),
                Value<int> packMinutes = const Value.absent(),
                Value<int> qtyPadariaFechados = const Value.absent(),
                Value<int> qtyReservaBranco = const Value.absent(),
                Value<int> qtyReservaVidro = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<bool> isOutOfStock = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductsCompanion(
                id: id,
                scaleCode: scaleCode,
                name: name,
                brand: brand,
                category: category,
                subCategory: subCategory,
                postOpenCode: postOpenCode,
                postOpenValidityDays: postOpenValidityDays,
                shelfLifeHours: shelfLifeHours,
                unitsPerPack: unitsPerPack,
                packagingType: packagingType,
                packagingFraction: packagingFraction,
                barcode: barcode,
                bagWeightGrams: bagWeightGrams,
                bakingGroup: bakingGroup,
                thawMinutes: thawMinutes,
                bakeMinutes: bakeMinutes,
                bakeTempC: bakeTempC,
                steamCount: steamCount,
                coolingMinutes: coolingMinutes,
                packMinutes: packMinutes,
                qtyPadariaFechados: qtyPadariaFechados,
                qtyReservaBranco: qtyReservaBranco,
                qtyReservaVidro: qtyReservaVidro,
                isActive: isActive,
                isOutOfStock: isOutOfStock,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String scaleCode,
                required String name,
                required String brand,
                required String category,
                Value<String> subCategory = const Value.absent(),
                Value<String?> postOpenCode = const Value.absent(),
                Value<int> postOpenValidityDays = const Value.absent(),
                Value<int> shelfLifeHours = const Value.absent(),
                Value<int> unitsPerPack = const Value.absent(),
                required String packagingType,
                Value<double> packagingFraction = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<int?> bagWeightGrams = const Value.absent(),
                Value<String?> bakingGroup = const Value.absent(),
                Value<int> thawMinutes = const Value.absent(),
                Value<int> bakeMinutes = const Value.absent(),
                Value<int> bakeTempC = const Value.absent(),
                Value<int> steamCount = const Value.absent(),
                Value<int> coolingMinutes = const Value.absent(),
                Value<int> packMinutes = const Value.absent(),
                Value<int> qtyPadariaFechados = const Value.absent(),
                Value<int> qtyReservaBranco = const Value.absent(),
                Value<int> qtyReservaVidro = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<bool> isOutOfStock = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductsCompanion.insert(
                id: id,
                scaleCode: scaleCode,
                name: name,
                brand: brand,
                category: category,
                subCategory: subCategory,
                postOpenCode: postOpenCode,
                postOpenValidityDays: postOpenValidityDays,
                shelfLifeHours: shelfLifeHours,
                unitsPerPack: unitsPerPack,
                packagingType: packagingType,
                packagingFraction: packagingFraction,
                barcode: barcode,
                bagWeightGrams: bagWeightGrams,
                bakingGroup: bakingGroup,
                thawMinutes: thawMinutes,
                bakeMinutes: bakeMinutes,
                bakeTempC: bakeTempC,
                steamCount: steamCount,
                coolingMinutes: coolingMinutes,
                packMinutes: packMinutes,
                qtyPadariaFechados: qtyPadariaFechados,
                qtyReservaBranco: qtyReservaBranco,
                qtyReservaVidro: qtyReservaVidro,
                isActive: isActive,
                isOutOfStock: isOutOfStock,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductsTable, Product>(table),
                  $$ProductsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                cdReceiptsRefs = false,
                openPackagesRefs = false,
                fornadaEntriesRefs = false,
                perdaEntriesRefs = false,
                freezerBagConsumptionLogsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (cdReceiptsRefs) db.cdReceipts,
                    if (openPackagesRefs) db.openPackages,
                    if (fornadaEntriesRefs) db.fornadaEntries,
                    if (perdaEntriesRefs) db.perdaEntries,
                    if (freezerBagConsumptionLogsRefs)
                      db.freezerBagConsumptionLogs,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (cdReceiptsRefs)
                        await $_getPrefetchedDataByColumns<
                          Product,
                          $ProductsTable,
                          CdReceipt,
                          $CdReceiptsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._cdReceiptsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).cdReceiptsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                      if (openPackagesRefs)
                        await $_getPrefetchedDataByColumns<
                          Product,
                          $ProductsTable,
                          OpenPackage,
                          $OpenPackagesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._openPackagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).openPackagesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                      if (fornadaEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Product,
                          $ProductsTable,
                          FornadaEntry,
                          $FornadaEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._fornadaEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).fornadaEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                      if (perdaEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Product,
                          $ProductsTable,
                          PerdaEntry,
                          $PerdaEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._perdaEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).perdaEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                      if (freezerBagConsumptionLogsRefs)
                        await $_getPrefetchedDataByColumns<
                          Product,
                          $ProductsTable,
                          FreezerBagConsumptionLog,
                          $FreezerBagConsumptionLogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._freezerBagConsumptionLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).freezerBagConsumptionLogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductsTable,
      Product,
      $$ProductsTableFilterComposer,
      $$ProductsTableOrderingComposer,
      $$ProductsTableAnnotationComposer,
      $$ProductsTableCreateCompanionBuilder,
      $$ProductsTableUpdateCompanionBuilder,
      (Product, $$ProductsTableReferences),
      Product,
      PrefetchHooks Function({
        bool cdReceiptsRefs,
        bool openPackagesRefs,
        bool fornadaEntriesRefs,
        bool perdaEntriesRefs,
        bool freezerBagConsumptionLogsRefs,
      })
    >;
typedef $$CdReceiptsTableCreateCompanionBuilder =
    CdReceiptsCompanion Function({
      required String id,
      required String productId,
      required String receivedDate,
      Value<String?> expiryDate,
      Value<String> destinationFreezer,
      required int sealedPacksQty,
      required int remainingSealedQty,
      Value<String?> batchNote,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$CdReceiptsTableUpdateCompanionBuilder =
    CdReceiptsCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<String> receivedDate,
      Value<String?> expiryDate,
      Value<String> destinationFreezer,
      Value<int> sealedPacksQty,
      Value<int> remainingSealedQty,
      Value<String?> batchNote,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$CdReceiptsTableReferences
    extends BaseReferences<_$AppDatabase, $CdReceiptsTable, CdReceipt> {
  $$CdReceiptsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('cd_receipts__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CdReceiptsTableFilterComposer
    extends Composer<_$AppDatabase, $CdReceiptsTable> {
  $$CdReceiptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receivedDate => $composableBuilder(
    column: $table.receivedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destinationFreezer => $composableBuilder(
    column: $table.destinationFreezer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sealedPacksQty => $composableBuilder(
    column: $table.sealedPacksQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remainingSealedQty => $composableBuilder(
    column: $table.remainingSealedQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchNote => $composableBuilder(
    column: $table.batchNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ProductsTableFilterComposer get productId {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CdReceiptsTableOrderingComposer
    extends Composer<_$AppDatabase, $CdReceiptsTable> {
  $$CdReceiptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receivedDate => $composableBuilder(
    column: $table.receivedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationFreezer => $composableBuilder(
    column: $table.destinationFreezer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sealedPacksQty => $composableBuilder(
    column: $table.sealedPacksQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remainingSealedQty => $composableBuilder(
    column: $table.remainingSealedQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchNote => $composableBuilder(
    column: $table.batchNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProductsTableOrderingComposer get productId {
    final $$ProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableOrderingComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CdReceiptsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CdReceiptsTable> {
  $$CdReceiptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get receivedDate => $composableBuilder(
    column: $table.receivedDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get destinationFreezer => $composableBuilder(
    column: $table.destinationFreezer,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sealedPacksQty => $composableBuilder(
    column: $table.sealedPacksQty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remainingSealedQty => $composableBuilder(
    column: $table.remainingSealedQty,
    builder: (column) => column,
  );

  GeneratedColumn<String> get batchNote =>
      $composableBuilder(column: $table.batchNote, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ProductsTableAnnotationComposer get productId {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CdReceiptsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CdReceiptsTable,
          CdReceipt,
          $$CdReceiptsTableFilterComposer,
          $$CdReceiptsTableOrderingComposer,
          $$CdReceiptsTableAnnotationComposer,
          $$CdReceiptsTableCreateCompanionBuilder,
          $$CdReceiptsTableUpdateCompanionBuilder,
          (CdReceipt, $$CdReceiptsTableReferences),
          CdReceipt,
          PrefetchHooks Function({bool productId})
        > {
  $$CdReceiptsTableTableManager(_$AppDatabase db, $CdReceiptsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CdReceiptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CdReceiptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CdReceiptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> receivedDate = const Value.absent(),
                Value<String?> expiryDate = const Value.absent(),
                Value<String> destinationFreezer = const Value.absent(),
                Value<int> sealedPacksQty = const Value.absent(),
                Value<int> remainingSealedQty = const Value.absent(),
                Value<String?> batchNote = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CdReceiptsCompanion(
                id: id,
                productId: productId,
                receivedDate: receivedDate,
                expiryDate: expiryDate,
                destinationFreezer: destinationFreezer,
                sealedPacksQty: sealedPacksQty,
                remainingSealedQty: remainingSealedQty,
                batchNote: batchNote,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                required String receivedDate,
                Value<String?> expiryDate = const Value.absent(),
                Value<String> destinationFreezer = const Value.absent(),
                required int sealedPacksQty,
                required int remainingSealedQty,
                Value<String?> batchNote = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CdReceiptsCompanion.insert(
                id: id,
                productId: productId,
                receivedDate: receivedDate,
                expiryDate: expiryDate,
                destinationFreezer: destinationFreezer,
                sealedPacksQty: sealedPacksQty,
                remainingSealedQty: remainingSealedQty,
                batchNote: batchNote,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CdReceiptsTable, CdReceipt>(table),
                  $$CdReceiptsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false}) {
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
                    if (productId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.productId,
                                referencedTable: $$CdReceiptsTableReferences
                                    ._productIdTable(db),
                                referencedColumn: $$CdReceiptsTableReferences
                                    ._productIdTable(db)
                                    .id,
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

typedef $$CdReceiptsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CdReceiptsTable,
      CdReceipt,
      $$CdReceiptsTableFilterComposer,
      $$CdReceiptsTableOrderingComposer,
      $$CdReceiptsTableAnnotationComposer,
      $$CdReceiptsTableCreateCompanionBuilder,
      $$CdReceiptsTableUpdateCompanionBuilder,
      (CdReceipt, $$CdReceiptsTableReferences),
      CdReceipt,
      PrefetchHooks Function({bool productId})
    >;
typedef $$OpenPackagesTableCreateCompanionBuilder =
    OpenPackagesCompanion Function({
      required String id,
      required String productId,
      required DateTime openedAt,
      required DateTime expiresAt,
      Value<String?> cdReceiptId,
      Value<String?> cdReceivedDate,
      Value<bool> isFinished,
      Value<DateTime?> finishedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$OpenPackagesTableUpdateCompanionBuilder =
    OpenPackagesCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<DateTime> openedAt,
      Value<DateTime> expiresAt,
      Value<String?> cdReceiptId,
      Value<String?> cdReceivedDate,
      Value<bool> isFinished,
      Value<DateTime?> finishedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$OpenPackagesTableReferences
    extends BaseReferences<_$AppDatabase, $OpenPackagesTable, OpenPackage> {
  $$OpenPackagesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('open_packages__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OpenPackagesTableFilterComposer
    extends Composer<_$AppDatabase, $OpenPackagesTable> {
  $$OpenPackagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cdReceiptId => $composableBuilder(
    column: $table.cdReceiptId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cdReceivedDate => $composableBuilder(
    column: $table.cdReceivedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ProductsTableFilterComposer get productId {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OpenPackagesTableOrderingComposer
    extends Composer<_$AppDatabase, $OpenPackagesTable> {
  $$OpenPackagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cdReceiptId => $composableBuilder(
    column: $table.cdReceiptId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cdReceivedDate => $composableBuilder(
    column: $table.cdReceivedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProductsTableOrderingComposer get productId {
    final $$ProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableOrderingComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OpenPackagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $OpenPackagesTable> {
  $$OpenPackagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<String> get cdReceiptId => $composableBuilder(
    column: $table.cdReceiptId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cdReceivedDate => $composableBuilder(
    column: $table.cdReceivedDate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ProductsTableAnnotationComposer get productId {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OpenPackagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OpenPackagesTable,
          OpenPackage,
          $$OpenPackagesTableFilterComposer,
          $$OpenPackagesTableOrderingComposer,
          $$OpenPackagesTableAnnotationComposer,
          $$OpenPackagesTableCreateCompanionBuilder,
          $$OpenPackagesTableUpdateCompanionBuilder,
          (OpenPackage, $$OpenPackagesTableReferences),
          OpenPackage,
          PrefetchHooks Function({bool productId})
        > {
  $$OpenPackagesTableTableManager(_$AppDatabase db, $OpenPackagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OpenPackagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OpenPackagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OpenPackagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<DateTime> openedAt = const Value.absent(),
                Value<DateTime> expiresAt = const Value.absent(),
                Value<String?> cdReceiptId = const Value.absent(),
                Value<String?> cdReceivedDate = const Value.absent(),
                Value<bool> isFinished = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OpenPackagesCompanion(
                id: id,
                productId: productId,
                openedAt: openedAt,
                expiresAt: expiresAt,
                cdReceiptId: cdReceiptId,
                cdReceivedDate: cdReceivedDate,
                isFinished: isFinished,
                finishedAt: finishedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                required DateTime openedAt,
                required DateTime expiresAt,
                Value<String?> cdReceiptId = const Value.absent(),
                Value<String?> cdReceivedDate = const Value.absent(),
                Value<bool> isFinished = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OpenPackagesCompanion.insert(
                id: id,
                productId: productId,
                openedAt: openedAt,
                expiresAt: expiresAt,
                cdReceiptId: cdReceiptId,
                cdReceivedDate: cdReceivedDate,
                isFinished: isFinished,
                finishedAt: finishedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OpenPackagesTable, OpenPackage>(table),
                  $$OpenPackagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false}) {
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
                    if (productId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.productId,
                                referencedTable: $$OpenPackagesTableReferences
                                    ._productIdTable(db),
                                referencedColumn: $$OpenPackagesTableReferences
                                    ._productIdTable(db)
                                    .id,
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

typedef $$OpenPackagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OpenPackagesTable,
      OpenPackage,
      $$OpenPackagesTableFilterComposer,
      $$OpenPackagesTableOrderingComposer,
      $$OpenPackagesTableAnnotationComposer,
      $$OpenPackagesTableCreateCompanionBuilder,
      $$OpenPackagesTableUpdateCompanionBuilder,
      (OpenPackage, $$OpenPackagesTableReferences),
      OpenPackage,
      PrefetchHooks Function({bool productId})
    >;
typedef $$ConsumablesTableCreateCompanionBuilder =
    ConsumablesCompanion Function({
      required String id,
      required String name,
      required String category,
      Value<int> priorityTier,
      Value<double> sealedQty,
      Value<String> unitLabel,
      Value<String?> postOpenCode,
      Value<int?> postOpenValidityDays,
      Value<String?> barcode,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$ConsumablesTableUpdateCompanionBuilder =
    ConsumablesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> category,
      Value<int> priorityTier,
      Value<double> sealedQty,
      Value<String> unitLabel,
      Value<String?> postOpenCode,
      Value<int?> postOpenValidityDays,
      Value<String?> barcode,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ConsumablesTableReferences
    extends BaseReferences<_$AppDatabase, $ConsumablesTable, Consumable> {
  $$ConsumablesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ConsumableOpenLogsTable, List<ConsumableOpenLog>>
  _consumableOpenLogsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.consumableOpenLogs,
        aliasName: 'consumables__id__consumable_open_logs__consumable_id',
      );

  $$ConsumableOpenLogsTableProcessedTableManager get consumableOpenLogsRefs {
    final manager = $$ConsumableOpenLogsTableTableManager(
      $_db,
      $_db.consumableOpenLogs,
    ).filter((f) => f.consumableId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _consumableOpenLogsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ConsumablesTableFilterComposer
    extends Composer<_$AppDatabase, $ConsumablesTable> {
  $$ConsumablesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priorityTier => $composableBuilder(
    column: $table.priorityTier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sealedQty => $composableBuilder(
    column: $table.sealedQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitLabel => $composableBuilder(
    column: $table.unitLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get postOpenCode => $composableBuilder(
    column: $table.postOpenCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get postOpenValidityDays => $composableBuilder(
    column: $table.postOpenValidityDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> consumableOpenLogsRefs(
    Expression<bool> Function($$ConsumableOpenLogsTableFilterComposer f) f,
  ) {
    final $$ConsumableOpenLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.consumableOpenLogs,
      getReferencedColumn: (t) => t.consumableId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConsumableOpenLogsTableFilterComposer(
            $db: $db,
            $table: $db.consumableOpenLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConsumablesTableOrderingComposer
    extends Composer<_$AppDatabase, $ConsumablesTable> {
  $$ConsumablesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priorityTier => $composableBuilder(
    column: $table.priorityTier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sealedQty => $composableBuilder(
    column: $table.sealedQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitLabel => $composableBuilder(
    column: $table.unitLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get postOpenCode => $composableBuilder(
    column: $table.postOpenCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get postOpenValidityDays => $composableBuilder(
    column: $table.postOpenValidityDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConsumablesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConsumablesTable> {
  $$ConsumablesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get priorityTier => $composableBuilder(
    column: $table.priorityTier,
    builder: (column) => column,
  );

  GeneratedColumn<double> get sealedQty =>
      $composableBuilder(column: $table.sealedQty, builder: (column) => column);

  GeneratedColumn<String> get unitLabel =>
      $composableBuilder(column: $table.unitLabel, builder: (column) => column);

  GeneratedColumn<String> get postOpenCode => $composableBuilder(
    column: $table.postOpenCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get postOpenValidityDays => $composableBuilder(
    column: $table.postOpenValidityDays,
    builder: (column) => column,
  );

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> consumableOpenLogsRefs<T extends Object>(
    Expression<T> Function($$ConsumableOpenLogsTableAnnotationComposer a) f,
  ) {
    final $$ConsumableOpenLogsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.consumableOpenLogs,
          getReferencedColumn: (t) => t.consumableId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ConsumableOpenLogsTableAnnotationComposer(
                $db: $db,
                $table: $db.consumableOpenLogs,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ConsumablesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConsumablesTable,
          Consumable,
          $$ConsumablesTableFilterComposer,
          $$ConsumablesTableOrderingComposer,
          $$ConsumablesTableAnnotationComposer,
          $$ConsumablesTableCreateCompanionBuilder,
          $$ConsumablesTableUpdateCompanionBuilder,
          (Consumable, $$ConsumablesTableReferences),
          Consumable,
          PrefetchHooks Function({bool consumableOpenLogsRefs})
        > {
  $$ConsumablesTableTableManager(_$AppDatabase db, $ConsumablesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConsumablesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConsumablesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConsumablesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> priorityTier = const Value.absent(),
                Value<double> sealedQty = const Value.absent(),
                Value<String> unitLabel = const Value.absent(),
                Value<String?> postOpenCode = const Value.absent(),
                Value<int?> postOpenValidityDays = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConsumablesCompanion(
                id: id,
                name: name,
                category: category,
                priorityTier: priorityTier,
                sealedQty: sealedQty,
                unitLabel: unitLabel,
                postOpenCode: postOpenCode,
                postOpenValidityDays: postOpenValidityDays,
                barcode: barcode,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String category,
                Value<int> priorityTier = const Value.absent(),
                Value<double> sealedQty = const Value.absent(),
                Value<String> unitLabel = const Value.absent(),
                Value<String?> postOpenCode = const Value.absent(),
                Value<int?> postOpenValidityDays = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConsumablesCompanion.insert(
                id: id,
                name: name,
                category: category,
                priorityTier: priorityTier,
                sealedQty: sealedQty,
                unitLabel: unitLabel,
                postOpenCode: postOpenCode,
                postOpenValidityDays: postOpenValidityDays,
                barcode: barcode,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConsumablesTable, Consumable>(table),
                  $$ConsumablesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({consumableOpenLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (consumableOpenLogsRefs) db.consumableOpenLogs,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (consumableOpenLogsRefs)
                    await $_getPrefetchedDataByColumns<
                      Consumable,
                      $ConsumablesTable,
                      ConsumableOpenLog,
                      $ConsumableOpenLogsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ConsumablesTableReferences
                          ._consumableOpenLogsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ConsumablesTableReferences(
                            db,
                            table,
                            p0,
                          ).consumableOpenLogsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'consumable_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ConsumablesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConsumablesTable,
      Consumable,
      $$ConsumablesTableFilterComposer,
      $$ConsumablesTableOrderingComposer,
      $$ConsumablesTableAnnotationComposer,
      $$ConsumablesTableCreateCompanionBuilder,
      $$ConsumablesTableUpdateCompanionBuilder,
      (Consumable, $$ConsumablesTableReferences),
      Consumable,
      PrefetchHooks Function({bool consumableOpenLogsRefs})
    >;
typedef $$ConsumableOpenLogsTableCreateCompanionBuilder =
    ConsumableOpenLogsCompanion Function({
      required String id,
      required String consumableId,
      required DateTime openedAt,
      required String contentAmount,
      Value<String?> notes,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$ConsumableOpenLogsTableUpdateCompanionBuilder =
    ConsumableOpenLogsCompanion Function({
      Value<String> id,
      Value<String> consumableId,
      Value<DateTime> openedAt,
      Value<String> contentAmount,
      Value<String?> notes,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ConsumableOpenLogsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ConsumableOpenLogsTable,
          ConsumableOpenLog
        > {
  $$ConsumableOpenLogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ConsumablesTable _consumableIdTable(_$AppDatabase db) => db
      .consumables
      .createAlias('consumable_open_logs__consumable_id__consumables__id');

  $$ConsumablesTableProcessedTableManager get consumableId {
    final $_column = $_itemColumn<String>('consumable_id')!;

    final manager = $$ConsumablesTableTableManager(
      $_db,
      $_db.consumables,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_consumableIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ConsumableOpenLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ConsumableOpenLogsTable> {
  $$ConsumableOpenLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentAmount => $composableBuilder(
    column: $table.contentAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ConsumablesTableFilterComposer get consumableId {
    final $$ConsumablesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.consumableId,
      referencedTable: $db.consumables,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConsumablesTableFilterComposer(
            $db: $db,
            $table: $db.consumables,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConsumableOpenLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConsumableOpenLogsTable> {
  $$ConsumableOpenLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentAmount => $composableBuilder(
    column: $table.contentAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ConsumablesTableOrderingComposer get consumableId {
    final $$ConsumablesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.consumableId,
      referencedTable: $db.consumables,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConsumablesTableOrderingComposer(
            $db: $db,
            $table: $db.consumables,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConsumableOpenLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConsumableOpenLogsTable> {
  $$ConsumableOpenLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumn<String> get contentAmount => $composableBuilder(
    column: $table.contentAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ConsumablesTableAnnotationComposer get consumableId {
    final $$ConsumablesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.consumableId,
      referencedTable: $db.consumables,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConsumablesTableAnnotationComposer(
            $db: $db,
            $table: $db.consumables,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConsumableOpenLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConsumableOpenLogsTable,
          ConsumableOpenLog,
          $$ConsumableOpenLogsTableFilterComposer,
          $$ConsumableOpenLogsTableOrderingComposer,
          $$ConsumableOpenLogsTableAnnotationComposer,
          $$ConsumableOpenLogsTableCreateCompanionBuilder,
          $$ConsumableOpenLogsTableUpdateCompanionBuilder,
          (ConsumableOpenLog, $$ConsumableOpenLogsTableReferences),
          ConsumableOpenLog,
          PrefetchHooks Function({bool consumableId})
        > {
  $$ConsumableOpenLogsTableTableManager(
    _$AppDatabase db,
    $ConsumableOpenLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConsumableOpenLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConsumableOpenLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConsumableOpenLogsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> consumableId = const Value.absent(),
                Value<DateTime> openedAt = const Value.absent(),
                Value<String> contentAmount = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConsumableOpenLogsCompanion(
                id: id,
                consumableId: consumableId,
                openedAt: openedAt,
                contentAmount: contentAmount,
                notes: notes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String consumableId,
                required DateTime openedAt,
                required String contentAmount,
                Value<String?> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConsumableOpenLogsCompanion.insert(
                id: id,
                consumableId: consumableId,
                openedAt: openedAt,
                contentAmount: contentAmount,
                notes: notes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConsumableOpenLogsTable, ConsumableOpenLog>(
                    table,
                  ),
                  $$ConsumableOpenLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({consumableId = false}) {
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
                    if (consumableId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.consumableId,
                                referencedTable:
                                    $$ConsumableOpenLogsTableReferences
                                        ._consumableIdTable(db),
                                referencedColumn:
                                    $$ConsumableOpenLogsTableReferences
                                        ._consumableIdTable(db)
                                        .id,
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

typedef $$ConsumableOpenLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConsumableOpenLogsTable,
      ConsumableOpenLog,
      $$ConsumableOpenLogsTableFilterComposer,
      $$ConsumableOpenLogsTableOrderingComposer,
      $$ConsumableOpenLogsTableAnnotationComposer,
      $$ConsumableOpenLogsTableCreateCompanionBuilder,
      $$ConsumableOpenLogsTableUpdateCompanionBuilder,
      (ConsumableOpenLog, $$ConsumableOpenLogsTableReferences),
      ConsumableOpenLog,
      PrefetchHooks Function({bool consumableId})
    >;
typedef $$BakingSessionsTableCreateCompanionBuilder =
    BakingSessionsCompanion Function({
      required String id,
      required String sessionDate,
      required DateTime startedAt,
      required int sessionNumber,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$BakingSessionsTableUpdateCompanionBuilder =
    BakingSessionsCompanion Function({
      Value<String> id,
      Value<String> sessionDate,
      Value<DateTime> startedAt,
      Value<int> sessionNumber,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$BakingSessionsTableReferences
    extends BaseReferences<_$AppDatabase, $BakingSessionsTable, BakingSession> {
  $$BakingSessionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$FornadaEntriesTable, List<FornadaEntry>>
  _fornadaEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.fornadaEntries,
    aliasName: 'baking_sessions__id__fornada_entries__session_id',
  );

  $$FornadaEntriesTableProcessedTableManager get fornadaEntriesRefs {
    final manager = $$FornadaEntriesTableTableManager(
      $_db,
      $_db.fornadaEntries,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_fornadaEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BakingSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $BakingSessionsTable> {
  $$BakingSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionDate => $composableBuilder(
    column: $table.sessionDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sessionNumber => $composableBuilder(
    column: $table.sessionNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> fornadaEntriesRefs(
    Expression<bool> Function($$FornadaEntriesTableFilterComposer f) f,
  ) {
    final $$FornadaEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fornadaEntries,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FornadaEntriesTableFilterComposer(
            $db: $db,
            $table: $db.fornadaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BakingSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $BakingSessionsTable> {
  $$BakingSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionDate => $composableBuilder(
    column: $table.sessionDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sessionNumber => $composableBuilder(
    column: $table.sessionNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BakingSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BakingSessionsTable> {
  $$BakingSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sessionDate => $composableBuilder(
    column: $table.sessionDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get sessionNumber => $composableBuilder(
    column: $table.sessionNumber,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> fornadaEntriesRefs<T extends Object>(
    Expression<T> Function($$FornadaEntriesTableAnnotationComposer a) f,
  ) {
    final $$FornadaEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fornadaEntries,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FornadaEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.fornadaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BakingSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BakingSessionsTable,
          BakingSession,
          $$BakingSessionsTableFilterComposer,
          $$BakingSessionsTableOrderingComposer,
          $$BakingSessionsTableAnnotationComposer,
          $$BakingSessionsTableCreateCompanionBuilder,
          $$BakingSessionsTableUpdateCompanionBuilder,
          (BakingSession, $$BakingSessionsTableReferences),
          BakingSession,
          PrefetchHooks Function({bool fornadaEntriesRefs})
        > {
  $$BakingSessionsTableTableManager(
    _$AppDatabase db,
    $BakingSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BakingSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BakingSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BakingSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionDate = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<int> sessionNumber = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BakingSessionsCompanion(
                id: id,
                sessionDate: sessionDate,
                startedAt: startedAt,
                sessionNumber: sessionNumber,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionDate,
                required DateTime startedAt,
                required int sessionNumber,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BakingSessionsCompanion.insert(
                id: id,
                sessionDate: sessionDate,
                startedAt: startedAt,
                sessionNumber: sessionNumber,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BakingSessionsTable, BakingSession>(table),
                  $$BakingSessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({fornadaEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (fornadaEntriesRefs) db.fornadaEntries,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (fornadaEntriesRefs)
                    await $_getPrefetchedDataByColumns<
                      BakingSession,
                      $BakingSessionsTable,
                      FornadaEntry,
                      $FornadaEntriesTable
                    >(
                      currentTable: table,
                      referencedTable: $$BakingSessionsTableReferences
                          ._fornadaEntriesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$BakingSessionsTableReferences(
                            db,
                            table,
                            p0,
                          ).fornadaEntriesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'session_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$BakingSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BakingSessionsTable,
      BakingSession,
      $$BakingSessionsTableFilterComposer,
      $$BakingSessionsTableOrderingComposer,
      $$BakingSessionsTableAnnotationComposer,
      $$BakingSessionsTableCreateCompanionBuilder,
      $$BakingSessionsTableUpdateCompanionBuilder,
      (BakingSession, $$BakingSessionsTableReferences),
      BakingSession,
      PrefetchHooks Function({bool fornadaEntriesRefs})
    >;
typedef $$FornadaEntriesTableCreateCompanionBuilder =
    FornadaEntriesCompanion Function({
      required String id,
      required String sessionId,
      required String productId,
      required int retailPacksQty,
      Value<int> bandejasQty,
      Value<int?> unitsPerPack,
      required String entryDate,
      Value<bool> isPromo,
      Value<String> promoType,
      Value<String> shiftTag,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$FornadaEntriesTableUpdateCompanionBuilder =
    FornadaEntriesCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<String> productId,
      Value<int> retailPacksQty,
      Value<int> bandejasQty,
      Value<int?> unitsPerPack,
      Value<String> entryDate,
      Value<bool> isPromo,
      Value<String> promoType,
      Value<String> shiftTag,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$FornadaEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $FornadaEntriesTable, FornadaEntry> {
  $$FornadaEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $BakingSessionsTable _sessionIdTable(_$AppDatabase db) => db
      .bakingSessions
      .createAlias('fornada_entries__session_id__baking_sessions__id');

  $$BakingSessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$BakingSessionsTableTableManager(
      $_db,
      $_db.bakingSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('fornada_entries__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FornadaEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $FornadaEntriesTable> {
  $$FornadaEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retailPacksQty => $composableBuilder(
    column: $table.retailPacksQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bandejasQty => $composableBuilder(
    column: $table.bandejasQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitsPerPack => $composableBuilder(
    column: $table.unitsPerPack,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryDate => $composableBuilder(
    column: $table.entryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPromo => $composableBuilder(
    column: $table.isPromo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promoType => $composableBuilder(
    column: $table.promoType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shiftTag => $composableBuilder(
    column: $table.shiftTag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$BakingSessionsTableFilterComposer get sessionId {
    final $$BakingSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.bakingSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BakingSessionsTableFilterComposer(
            $db: $db,
            $table: $db.bakingSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableFilterComposer get productId {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FornadaEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $FornadaEntriesTable> {
  $$FornadaEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retailPacksQty => $composableBuilder(
    column: $table.retailPacksQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bandejasQty => $composableBuilder(
    column: $table.bandejasQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitsPerPack => $composableBuilder(
    column: $table.unitsPerPack,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryDate => $composableBuilder(
    column: $table.entryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPromo => $composableBuilder(
    column: $table.isPromo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promoType => $composableBuilder(
    column: $table.promoType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shiftTag => $composableBuilder(
    column: $table.shiftTag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$BakingSessionsTableOrderingComposer get sessionId {
    final $$BakingSessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.bakingSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BakingSessionsTableOrderingComposer(
            $db: $db,
            $table: $db.bakingSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableOrderingComposer get productId {
    final $$ProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableOrderingComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FornadaEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FornadaEntriesTable> {
  $$FornadaEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get retailPacksQty => $composableBuilder(
    column: $table.retailPacksQty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bandejasQty => $composableBuilder(
    column: $table.bandejasQty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unitsPerPack => $composableBuilder(
    column: $table.unitsPerPack,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entryDate =>
      $composableBuilder(column: $table.entryDate, builder: (column) => column);

  GeneratedColumn<bool> get isPromo =>
      $composableBuilder(column: $table.isPromo, builder: (column) => column);

  GeneratedColumn<String> get promoType =>
      $composableBuilder(column: $table.promoType, builder: (column) => column);

  GeneratedColumn<String> get shiftTag =>
      $composableBuilder(column: $table.shiftTag, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$BakingSessionsTableAnnotationComposer get sessionId {
    final $$BakingSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.bakingSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BakingSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.bakingSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableAnnotationComposer get productId {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FornadaEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FornadaEntriesTable,
          FornadaEntry,
          $$FornadaEntriesTableFilterComposer,
          $$FornadaEntriesTableOrderingComposer,
          $$FornadaEntriesTableAnnotationComposer,
          $$FornadaEntriesTableCreateCompanionBuilder,
          $$FornadaEntriesTableUpdateCompanionBuilder,
          (FornadaEntry, $$FornadaEntriesTableReferences),
          FornadaEntry,
          PrefetchHooks Function({bool sessionId, bool productId})
        > {
  $$FornadaEntriesTableTableManager(
    _$AppDatabase db,
    $FornadaEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FornadaEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FornadaEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FornadaEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<int> retailPacksQty = const Value.absent(),
                Value<int> bandejasQty = const Value.absent(),
                Value<int?> unitsPerPack = const Value.absent(),
                Value<String> entryDate = const Value.absent(),
                Value<bool> isPromo = const Value.absent(),
                Value<String> promoType = const Value.absent(),
                Value<String> shiftTag = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FornadaEntriesCompanion(
                id: id,
                sessionId: sessionId,
                productId: productId,
                retailPacksQty: retailPacksQty,
                bandejasQty: bandejasQty,
                unitsPerPack: unitsPerPack,
                entryDate: entryDate,
                isPromo: isPromo,
                promoType: promoType,
                shiftTag: shiftTag,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String productId,
                required int retailPacksQty,
                Value<int> bandejasQty = const Value.absent(),
                Value<int?> unitsPerPack = const Value.absent(),
                required String entryDate,
                Value<bool> isPromo = const Value.absent(),
                Value<String> promoType = const Value.absent(),
                Value<String> shiftTag = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FornadaEntriesCompanion.insert(
                id: id,
                sessionId: sessionId,
                productId: productId,
                retailPacksQty: retailPacksQty,
                bandejasQty: bandejasQty,
                unitsPerPack: unitsPerPack,
                entryDate: entryDate,
                isPromo: isPromo,
                promoType: promoType,
                shiftTag: shiftTag,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FornadaEntriesTable, FornadaEntry>(table),
                  $$FornadaEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false, productId = false}) {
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
                    if (sessionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionId,
                                referencedTable: $$FornadaEntriesTableReferences
                                    ._sessionIdTable(db),
                                referencedColumn:
                                    $$FornadaEntriesTableReferences
                                        ._sessionIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (productId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.productId,
                                referencedTable: $$FornadaEntriesTableReferences
                                    ._productIdTable(db),
                                referencedColumn:
                                    $$FornadaEntriesTableReferences
                                        ._productIdTable(db)
                                        .id,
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

typedef $$FornadaEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FornadaEntriesTable,
      FornadaEntry,
      $$FornadaEntriesTableFilterComposer,
      $$FornadaEntriesTableOrderingComposer,
      $$FornadaEntriesTableAnnotationComposer,
      $$FornadaEntriesTableCreateCompanionBuilder,
      $$FornadaEntriesTableUpdateCompanionBuilder,
      (FornadaEntry, $$FornadaEntriesTableReferences),
      FornadaEntry,
      PrefetchHooks Function({bool sessionId, bool productId})
    >;
typedef $$PerdaEntriesTableCreateCompanionBuilder =
    PerdaEntriesCompanion Function({
      required String id,
      required String productId,
      required String originDate,
      required String loggedDate,
      Value<String?> causeDate,
      Value<String?> openPackageId,
      required int retailPacksQty,
      Value<int?> unitsPerPack,
      Value<String> cause,
      Value<String?> notes,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$PerdaEntriesTableUpdateCompanionBuilder =
    PerdaEntriesCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<String> originDate,
      Value<String> loggedDate,
      Value<String?> causeDate,
      Value<String?> openPackageId,
      Value<int> retailPacksQty,
      Value<int?> unitsPerPack,
      Value<String> cause,
      Value<String?> notes,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$PerdaEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $PerdaEntriesTable, PerdaEntry> {
  $$PerdaEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('perda_entries__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PerdaEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $PerdaEntriesTable> {
  $$PerdaEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originDate => $composableBuilder(
    column: $table.originDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get causeDate => $composableBuilder(
    column: $table.causeDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get openPackageId => $composableBuilder(
    column: $table.openPackageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retailPacksQty => $composableBuilder(
    column: $table.retailPacksQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitsPerPack => $composableBuilder(
    column: $table.unitsPerPack,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cause => $composableBuilder(
    column: $table.cause,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ProductsTableFilterComposer get productId {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PerdaEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $PerdaEntriesTable> {
  $$PerdaEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originDate => $composableBuilder(
    column: $table.originDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get causeDate => $composableBuilder(
    column: $table.causeDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openPackageId => $composableBuilder(
    column: $table.openPackageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retailPacksQty => $composableBuilder(
    column: $table.retailPacksQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitsPerPack => $composableBuilder(
    column: $table.unitsPerPack,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cause => $composableBuilder(
    column: $table.cause,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProductsTableOrderingComposer get productId {
    final $$ProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableOrderingComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PerdaEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PerdaEntriesTable> {
  $$PerdaEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get originDate => $composableBuilder(
    column: $table.originDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get causeDate =>
      $composableBuilder(column: $table.causeDate, builder: (column) => column);

  GeneratedColumn<String> get openPackageId => $composableBuilder(
    column: $table.openPackageId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retailPacksQty => $composableBuilder(
    column: $table.retailPacksQty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unitsPerPack => $composableBuilder(
    column: $table.unitsPerPack,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cause =>
      $composableBuilder(column: $table.cause, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ProductsTableAnnotationComposer get productId {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PerdaEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PerdaEntriesTable,
          PerdaEntry,
          $$PerdaEntriesTableFilterComposer,
          $$PerdaEntriesTableOrderingComposer,
          $$PerdaEntriesTableAnnotationComposer,
          $$PerdaEntriesTableCreateCompanionBuilder,
          $$PerdaEntriesTableUpdateCompanionBuilder,
          (PerdaEntry, $$PerdaEntriesTableReferences),
          PerdaEntry,
          PrefetchHooks Function({bool productId})
        > {
  $$PerdaEntriesTableTableManager(_$AppDatabase db, $PerdaEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PerdaEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PerdaEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PerdaEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> originDate = const Value.absent(),
                Value<String> loggedDate = const Value.absent(),
                Value<String?> causeDate = const Value.absent(),
                Value<String?> openPackageId = const Value.absent(),
                Value<int> retailPacksQty = const Value.absent(),
                Value<int?> unitsPerPack = const Value.absent(),
                Value<String> cause = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PerdaEntriesCompanion(
                id: id,
                productId: productId,
                originDate: originDate,
                loggedDate: loggedDate,
                causeDate: causeDate,
                openPackageId: openPackageId,
                retailPacksQty: retailPacksQty,
                unitsPerPack: unitsPerPack,
                cause: cause,
                notes: notes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                required String originDate,
                required String loggedDate,
                Value<String?> causeDate = const Value.absent(),
                Value<String?> openPackageId = const Value.absent(),
                required int retailPacksQty,
                Value<int?> unitsPerPack = const Value.absent(),
                Value<String> cause = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PerdaEntriesCompanion.insert(
                id: id,
                productId: productId,
                originDate: originDate,
                loggedDate: loggedDate,
                causeDate: causeDate,
                openPackageId: openPackageId,
                retailPacksQty: retailPacksQty,
                unitsPerPack: unitsPerPack,
                cause: cause,
                notes: notes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PerdaEntriesTable, PerdaEntry>(table),
                  $$PerdaEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false}) {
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
                    if (productId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.productId,
                                referencedTable: $$PerdaEntriesTableReferences
                                    ._productIdTable(db),
                                referencedColumn: $$PerdaEntriesTableReferences
                                    ._productIdTable(db)
                                    .id,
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

typedef $$PerdaEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PerdaEntriesTable,
      PerdaEntry,
      $$PerdaEntriesTableFilterComposer,
      $$PerdaEntriesTableOrderingComposer,
      $$PerdaEntriesTableAnnotationComposer,
      $$PerdaEntriesTableCreateCompanionBuilder,
      $$PerdaEntriesTableUpdateCompanionBuilder,
      (PerdaEntry, $$PerdaEntriesTableReferences),
      PerdaEntry,
      PrefetchHooks Function({bool productId})
    >;
typedef $$IndustrialCatalogTableCreateCompanionBuilder =
    IndustrialCatalogCompanion Function({
      required String id,
      Value<String> barcode,
      required String name,
      Value<String> brand,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$IndustrialCatalogTableUpdateCompanionBuilder =
    IndustrialCatalogCompanion Function({
      Value<String> id,
      Value<String> barcode,
      Value<String> name,
      Value<String> brand,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$IndustrialCatalogTableFilterComposer
    extends Composer<_$AppDatabase, $IndustrialCatalogTable> {
  $$IndustrialCatalogTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IndustrialCatalogTableOrderingComposer
    extends Composer<_$AppDatabase, $IndustrialCatalogTable> {
  $$IndustrialCatalogTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IndustrialCatalogTableAnnotationComposer
    extends Composer<_$AppDatabase, $IndustrialCatalogTable> {
  $$IndustrialCatalogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$IndustrialCatalogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IndustrialCatalogTable,
          IndustrialCatalogItem,
          $$IndustrialCatalogTableFilterComposer,
          $$IndustrialCatalogTableOrderingComposer,
          $$IndustrialCatalogTableAnnotationComposer,
          $$IndustrialCatalogTableCreateCompanionBuilder,
          $$IndustrialCatalogTableUpdateCompanionBuilder,
          (
            IndustrialCatalogItem,
            BaseReferences<
              _$AppDatabase,
              $IndustrialCatalogTable,
              IndustrialCatalogItem
            >,
          ),
          IndustrialCatalogItem,
          PrefetchHooks Function()
        > {
  $$IndustrialCatalogTableTableManager(
    _$AppDatabase db,
    $IndustrialCatalogTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndustrialCatalogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndustrialCatalogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndustrialCatalogTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> barcode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> brand = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndustrialCatalogCompanion(
                id: id,
                barcode: barcode,
                name: name,
                brand: brand,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> barcode = const Value.absent(),
                required String name,
                Value<String> brand = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndustrialCatalogCompanion.insert(
                id: id,
                barcode: barcode,
                name: name,
                brand: brand,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndustrialCatalogTable, IndustrialCatalogItem>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $IndustrialCatalogTable,
                    IndustrialCatalogItem
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IndustrialCatalogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IndustrialCatalogTable,
      IndustrialCatalogItem,
      $$IndustrialCatalogTableFilterComposer,
      $$IndustrialCatalogTableOrderingComposer,
      $$IndustrialCatalogTableAnnotationComposer,
      $$IndustrialCatalogTableCreateCompanionBuilder,
      $$IndustrialCatalogTableUpdateCompanionBuilder,
      (
        IndustrialCatalogItem,
        BaseReferences<
          _$AppDatabase,
          $IndustrialCatalogTable,
          IndustrialCatalogItem
        >,
      ),
      IndustrialCatalogItem,
      PrefetchHooks Function()
    >;
typedef $$IndustrialBreadsTableCreateCompanionBuilder =
    IndustrialBreadsCompanion Function({
      required String id,
      Value<String?> catalogId,
      required String barcode,
      required String name,
      Value<String> brand,
      required int quantity,
      Value<int?> initialQty,
      required String expiryDate,
      Value<String> status,
      Value<String?> reducedAt,
      Value<String> batchOrigin,
      Value<String?> receivedDate,
      Value<int?> receivedQty,
      Value<int?> lastCountedQty,
      Value<DateTime?> lastCountedAt,
      Value<int?> discountEntryQty,
      Value<DateTime?> closedAt,
      Value<bool> autoClosed,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$IndustrialBreadsTableUpdateCompanionBuilder =
    IndustrialBreadsCompanion Function({
      Value<String> id,
      Value<String?> catalogId,
      Value<String> barcode,
      Value<String> name,
      Value<String> brand,
      Value<int> quantity,
      Value<int?> initialQty,
      Value<String> expiryDate,
      Value<String> status,
      Value<String?> reducedAt,
      Value<String> batchOrigin,
      Value<String?> receivedDate,
      Value<int?> receivedQty,
      Value<int?> lastCountedQty,
      Value<DateTime?> lastCountedAt,
      Value<int?> discountEntryQty,
      Value<DateTime?> closedAt,
      Value<bool> autoClosed,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$IndustrialBreadsTableFilterComposer
    extends Composer<_$AppDatabase, $IndustrialBreadsTable> {
  $$IndustrialBreadsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get catalogId => $composableBuilder(
    column: $table.catalogId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get initialQty => $composableBuilder(
    column: $table.initialQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reducedAt => $composableBuilder(
    column: $table.reducedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchOrigin => $composableBuilder(
    column: $table.batchOrigin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receivedDate => $composableBuilder(
    column: $table.receivedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedQty => $composableBuilder(
    column: $table.receivedQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastCountedQty => $composableBuilder(
    column: $table.lastCountedQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastCountedAt => $composableBuilder(
    column: $table.lastCountedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discountEntryQty => $composableBuilder(
    column: $table.discountEntryQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoClosed => $composableBuilder(
    column: $table.autoClosed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IndustrialBreadsTableOrderingComposer
    extends Composer<_$AppDatabase, $IndustrialBreadsTable> {
  $$IndustrialBreadsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get catalogId => $composableBuilder(
    column: $table.catalogId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get initialQty => $composableBuilder(
    column: $table.initialQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reducedAt => $composableBuilder(
    column: $table.reducedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchOrigin => $composableBuilder(
    column: $table.batchOrigin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receivedDate => $composableBuilder(
    column: $table.receivedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedQty => $composableBuilder(
    column: $table.receivedQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastCountedQty => $composableBuilder(
    column: $table.lastCountedQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastCountedAt => $composableBuilder(
    column: $table.lastCountedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discountEntryQty => $composableBuilder(
    column: $table.discountEntryQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoClosed => $composableBuilder(
    column: $table.autoClosed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IndustrialBreadsTableAnnotationComposer
    extends Composer<_$AppDatabase, $IndustrialBreadsTable> {
  $$IndustrialBreadsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get catalogId =>
      $composableBuilder(column: $table.catalogId, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<int> get initialQty => $composableBuilder(
    column: $table.initialQty,
    builder: (column) => column,
  );

  GeneratedColumn<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get reducedAt =>
      $composableBuilder(column: $table.reducedAt, builder: (column) => column);

  GeneratedColumn<String> get batchOrigin => $composableBuilder(
    column: $table.batchOrigin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receivedDate => $composableBuilder(
    column: $table.receivedDate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedQty => $composableBuilder(
    column: $table.receivedQty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastCountedQty => $composableBuilder(
    column: $table.lastCountedQty,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastCountedAt => $composableBuilder(
    column: $table.lastCountedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get discountEntryQty => $composableBuilder(
    column: $table.discountEntryQty,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => column);

  GeneratedColumn<bool> get autoClosed => $composableBuilder(
    column: $table.autoClosed,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$IndustrialBreadsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IndustrialBreadsTable,
          IndustrialBread,
          $$IndustrialBreadsTableFilterComposer,
          $$IndustrialBreadsTableOrderingComposer,
          $$IndustrialBreadsTableAnnotationComposer,
          $$IndustrialBreadsTableCreateCompanionBuilder,
          $$IndustrialBreadsTableUpdateCompanionBuilder,
          (
            IndustrialBread,
            BaseReferences<
              _$AppDatabase,
              $IndustrialBreadsTable,
              IndustrialBread
            >,
          ),
          IndustrialBread,
          PrefetchHooks Function()
        > {
  $$IndustrialBreadsTableTableManager(
    _$AppDatabase db,
    $IndustrialBreadsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndustrialBreadsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndustrialBreadsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndustrialBreadsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> catalogId = const Value.absent(),
                Value<String> barcode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> brand = const Value.absent(),
                Value<int> quantity = const Value.absent(),
                Value<int?> initialQty = const Value.absent(),
                Value<String> expiryDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> reducedAt = const Value.absent(),
                Value<String> batchOrigin = const Value.absent(),
                Value<String?> receivedDate = const Value.absent(),
                Value<int?> receivedQty = const Value.absent(),
                Value<int?> lastCountedQty = const Value.absent(),
                Value<DateTime?> lastCountedAt = const Value.absent(),
                Value<int?> discountEntryQty = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<bool> autoClosed = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndustrialBreadsCompanion(
                id: id,
                catalogId: catalogId,
                barcode: barcode,
                name: name,
                brand: brand,
                quantity: quantity,
                initialQty: initialQty,
                expiryDate: expiryDate,
                status: status,
                reducedAt: reducedAt,
                batchOrigin: batchOrigin,
                receivedDate: receivedDate,
                receivedQty: receivedQty,
                lastCountedQty: lastCountedQty,
                lastCountedAt: lastCountedAt,
                discountEntryQty: discountEntryQty,
                closedAt: closedAt,
                autoClosed: autoClosed,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> catalogId = const Value.absent(),
                required String barcode,
                required String name,
                Value<String> brand = const Value.absent(),
                required int quantity,
                Value<int?> initialQty = const Value.absent(),
                required String expiryDate,
                Value<String> status = const Value.absent(),
                Value<String?> reducedAt = const Value.absent(),
                Value<String> batchOrigin = const Value.absent(),
                Value<String?> receivedDate = const Value.absent(),
                Value<int?> receivedQty = const Value.absent(),
                Value<int?> lastCountedQty = const Value.absent(),
                Value<DateTime?> lastCountedAt = const Value.absent(),
                Value<int?> discountEntryQty = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<bool> autoClosed = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndustrialBreadsCompanion.insert(
                id: id,
                catalogId: catalogId,
                barcode: barcode,
                name: name,
                brand: brand,
                quantity: quantity,
                initialQty: initialQty,
                expiryDate: expiryDate,
                status: status,
                reducedAt: reducedAt,
                batchOrigin: batchOrigin,
                receivedDate: receivedDate,
                receivedQty: receivedQty,
                lastCountedQty: lastCountedQty,
                lastCountedAt: lastCountedAt,
                discountEntryQty: discountEntryQty,
                closedAt: closedAt,
                autoClosed: autoClosed,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndustrialBreadsTable, IndustrialBread>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $IndustrialBreadsTable,
                    IndustrialBread
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IndustrialBreadsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IndustrialBreadsTable,
      IndustrialBread,
      $$IndustrialBreadsTableFilterComposer,
      $$IndustrialBreadsTableOrderingComposer,
      $$IndustrialBreadsTableAnnotationComposer,
      $$IndustrialBreadsTableCreateCompanionBuilder,
      $$IndustrialBreadsTableUpdateCompanionBuilder,
      (
        IndustrialBread,
        BaseReferences<_$AppDatabase, $IndustrialBreadsTable, IndustrialBread>,
      ),
      IndustrialBread,
      PrefetchHooks Function()
    >;
typedef $$CleaningTasksTableCreateCompanionBuilder =
    CleaningTasksCompanion Function({
      required String id,
      required String equipment,
      required String frequency,
      required String triggerTime,
      required String toolsAndChemicals,
      required String procedureText,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$CleaningTasksTableUpdateCompanionBuilder =
    CleaningTasksCompanion Function({
      Value<String> id,
      Value<String> equipment,
      Value<String> frequency,
      Value<String> triggerTime,
      Value<String> toolsAndChemicals,
      Value<String> procedureText,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$CleaningTasksTableReferences
    extends BaseReferences<_$AppDatabase, $CleaningTasksTable, CleaningTask> {
  $$CleaningTasksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$CleaningLogsTable, List<CleaningLog>>
  _cleaningLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.cleaningLogs,
    aliasName: 'cleaning_tasks__id__cleaning_logs__task_id',
  );

  $$CleaningLogsTableProcessedTableManager get cleaningLogsRefs {
    final manager = $$CleaningLogsTableTableManager(
      $_db,
      $_db.cleaningLogs,
    ).filter((f) => f.taskId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_cleaningLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CleaningTasksTableFilterComposer
    extends Composer<_$AppDatabase, $CleaningTasksTable> {
  $$CleaningTasksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equipment => $composableBuilder(
    column: $table.equipment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get triggerTime => $composableBuilder(
    column: $table.triggerTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toolsAndChemicals => $composableBuilder(
    column: $table.toolsAndChemicals,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get procedureText => $composableBuilder(
    column: $table.procedureText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> cleaningLogsRefs(
    Expression<bool> Function($$CleaningLogsTableFilterComposer f) f,
  ) {
    final $$CleaningLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cleaningLogs,
      getReferencedColumn: (t) => t.taskId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CleaningLogsTableFilterComposer(
            $db: $db,
            $table: $db.cleaningLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CleaningTasksTableOrderingComposer
    extends Composer<_$AppDatabase, $CleaningTasksTable> {
  $$CleaningTasksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equipment => $composableBuilder(
    column: $table.equipment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get triggerTime => $composableBuilder(
    column: $table.triggerTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toolsAndChemicals => $composableBuilder(
    column: $table.toolsAndChemicals,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get procedureText => $composableBuilder(
    column: $table.procedureText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CleaningTasksTableAnnotationComposer
    extends Composer<_$AppDatabase, $CleaningTasksTable> {
  $$CleaningTasksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => column);

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<String> get triggerTime => $composableBuilder(
    column: $table.triggerTime,
    builder: (column) => column,
  );

  GeneratedColumn<String> get toolsAndChemicals => $composableBuilder(
    column: $table.toolsAndChemicals,
    builder: (column) => column,
  );

  GeneratedColumn<String> get procedureText => $composableBuilder(
    column: $table.procedureText,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> cleaningLogsRefs<T extends Object>(
    Expression<T> Function($$CleaningLogsTableAnnotationComposer a) f,
  ) {
    final $$CleaningLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cleaningLogs,
      getReferencedColumn: (t) => t.taskId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CleaningLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.cleaningLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CleaningTasksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CleaningTasksTable,
          CleaningTask,
          $$CleaningTasksTableFilterComposer,
          $$CleaningTasksTableOrderingComposer,
          $$CleaningTasksTableAnnotationComposer,
          $$CleaningTasksTableCreateCompanionBuilder,
          $$CleaningTasksTableUpdateCompanionBuilder,
          (CleaningTask, $$CleaningTasksTableReferences),
          CleaningTask,
          PrefetchHooks Function({bool cleaningLogsRefs})
        > {
  $$CleaningTasksTableTableManager(_$AppDatabase db, $CleaningTasksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CleaningTasksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CleaningTasksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CleaningTasksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> equipment = const Value.absent(),
                Value<String> frequency = const Value.absent(),
                Value<String> triggerTime = const Value.absent(),
                Value<String> toolsAndChemicals = const Value.absent(),
                Value<String> procedureText = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CleaningTasksCompanion(
                id: id,
                equipment: equipment,
                frequency: frequency,
                triggerTime: triggerTime,
                toolsAndChemicals: toolsAndChemicals,
                procedureText: procedureText,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String equipment,
                required String frequency,
                required String triggerTime,
                required String toolsAndChemicals,
                required String procedureText,
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CleaningTasksCompanion.insert(
                id: id,
                equipment: equipment,
                frequency: frequency,
                triggerTime: triggerTime,
                toolsAndChemicals: toolsAndChemicals,
                procedureText: procedureText,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CleaningTasksTable, CleaningTask>(table),
                  $$CleaningTasksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cleaningLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (cleaningLogsRefs) db.cleaningLogs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (cleaningLogsRefs)
                    await $_getPrefetchedDataByColumns<
                      CleaningTask,
                      $CleaningTasksTable,
                      CleaningLog,
                      $CleaningLogsTable
                    >(
                      currentTable: table,
                      referencedTable: $$CleaningTasksTableReferences
                          ._cleaningLogsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CleaningTasksTableReferences(
                            db,
                            table,
                            p0,
                          ).cleaningLogsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'task_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CleaningTasksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CleaningTasksTable,
      CleaningTask,
      $$CleaningTasksTableFilterComposer,
      $$CleaningTasksTableOrderingComposer,
      $$CleaningTasksTableAnnotationComposer,
      $$CleaningTasksTableCreateCompanionBuilder,
      $$CleaningTasksTableUpdateCompanionBuilder,
      (CleaningTask, $$CleaningTasksTableReferences),
      CleaningTask,
      PrefetchHooks Function({bool cleaningLogsRefs})
    >;
typedef $$CleaningLogsTableCreateCompanionBuilder =
    CleaningLogsCompanion Function({
      required String id,
      required String taskId,
      required String scheduledDate,
      required String status,
      Value<String?> delayNote,
      Value<DateTime> loggedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$CleaningLogsTableUpdateCompanionBuilder =
    CleaningLogsCompanion Function({
      Value<String> id,
      Value<String> taskId,
      Value<String> scheduledDate,
      Value<String> status,
      Value<String?> delayNote,
      Value<DateTime> loggedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$CleaningLogsTableReferences
    extends BaseReferences<_$AppDatabase, $CleaningLogsTable, CleaningLog> {
  $$CleaningLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CleaningTasksTable _taskIdTable(_$AppDatabase db) => db.cleaningTasks
      .createAlias('cleaning_logs__task_id__cleaning_tasks__id');

  $$CleaningTasksTableProcessedTableManager get taskId {
    final $_column = $_itemColumn<String>('task_id')!;

    final manager = $$CleaningTasksTableTableManager(
      $_db,
      $_db.cleaningTasks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_taskIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CleaningLogsTableFilterComposer
    extends Composer<_$AppDatabase, $CleaningLogsTable> {
  $$CleaningLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get delayNote => $composableBuilder(
    column: $table.delayNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CleaningTasksTableFilterComposer get taskId {
    final $$CleaningTasksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.cleaningTasks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CleaningTasksTableFilterComposer(
            $db: $db,
            $table: $db.cleaningTasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CleaningLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $CleaningLogsTable> {
  $$CleaningLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get delayNote => $composableBuilder(
    column: $table.delayNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CleaningTasksTableOrderingComposer get taskId {
    final $$CleaningTasksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.cleaningTasks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CleaningTasksTableOrderingComposer(
            $db: $db,
            $table: $db.cleaningTasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CleaningLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CleaningLogsTable> {
  $$CleaningLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get delayNote =>
      $composableBuilder(column: $table.delayNote, builder: (column) => column);

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$CleaningTasksTableAnnotationComposer get taskId {
    final $$CleaningTasksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.cleaningTasks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CleaningTasksTableAnnotationComposer(
            $db: $db,
            $table: $db.cleaningTasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CleaningLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CleaningLogsTable,
          CleaningLog,
          $$CleaningLogsTableFilterComposer,
          $$CleaningLogsTableOrderingComposer,
          $$CleaningLogsTableAnnotationComposer,
          $$CleaningLogsTableCreateCompanionBuilder,
          $$CleaningLogsTableUpdateCompanionBuilder,
          (CleaningLog, $$CleaningLogsTableReferences),
          CleaningLog,
          PrefetchHooks Function({bool taskId})
        > {
  $$CleaningLogsTableTableManager(_$AppDatabase db, $CleaningLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CleaningLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CleaningLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CleaningLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> taskId = const Value.absent(),
                Value<String> scheduledDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> delayNote = const Value.absent(),
                Value<DateTime> loggedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CleaningLogsCompanion(
                id: id,
                taskId: taskId,
                scheduledDate: scheduledDate,
                status: status,
                delayNote: delayNote,
                loggedAt: loggedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String taskId,
                required String scheduledDate,
                required String status,
                Value<String?> delayNote = const Value.absent(),
                Value<DateTime> loggedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CleaningLogsCompanion.insert(
                id: id,
                taskId: taskId,
                scheduledDate: scheduledDate,
                status: status,
                delayNote: delayNote,
                loggedAt: loggedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CleaningLogsTable, CleaningLog>(table),
                  $$CleaningLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({taskId = false}) {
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
                    if (taskId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.taskId,
                                referencedTable: $$CleaningLogsTableReferences
                                    ._taskIdTable(db),
                                referencedColumn: $$CleaningLogsTableReferences
                                    ._taskIdTable(db)
                                    .id,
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

typedef $$CleaningLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CleaningLogsTable,
      CleaningLog,
      $$CleaningLogsTableFilterComposer,
      $$CleaningLogsTableOrderingComposer,
      $$CleaningLogsTableAnnotationComposer,
      $$CleaningLogsTableCreateCompanionBuilder,
      $$CleaningLogsTableUpdateCompanionBuilder,
      (CleaningLog, $$CleaningLogsTableReferences),
      CleaningLog,
      PrefetchHooks Function({bool taskId})
    >;
typedef $$StockAlertsTableCreateCompanionBuilder =
    StockAlertsCompanion Function({
      required String id,
      required String itemId,
      required String itemType,
      Value<String> status,
      Value<double?> daysRemainingEst,
      required String message,
      Value<String?> resolutionReason,
      Value<DateTime?> resolvedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$StockAlertsTableUpdateCompanionBuilder =
    StockAlertsCompanion Function({
      Value<String> id,
      Value<String> itemId,
      Value<String> itemType,
      Value<String> status,
      Value<double?> daysRemainingEst,
      Value<String> message,
      Value<String?> resolutionReason,
      Value<DateTime?> resolvedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$StockAlertsTableFilterComposer
    extends Composer<_$AppDatabase, $StockAlertsTable> {
  $$StockAlertsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get daysRemainingEst => $composableBuilder(
    column: $table.daysRemainingEst,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolutionReason => $composableBuilder(
    column: $table.resolutionReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StockAlertsTableOrderingComposer
    extends Composer<_$AppDatabase, $StockAlertsTable> {
  $$StockAlertsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get daysRemainingEst => $composableBuilder(
    column: $table.daysRemainingEst,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolutionReason => $composableBuilder(
    column: $table.resolutionReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StockAlertsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StockAlertsTable> {
  $$StockAlertsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get daysRemainingEst => $composableBuilder(
    column: $table.daysRemainingEst,
    builder: (column) => column,
  );

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<String> get resolutionReason => $composableBuilder(
    column: $table.resolutionReason,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StockAlertsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StockAlertsTable,
          StockAlert,
          $$StockAlertsTableFilterComposer,
          $$StockAlertsTableOrderingComposer,
          $$StockAlertsTableAnnotationComposer,
          $$StockAlertsTableCreateCompanionBuilder,
          $$StockAlertsTableUpdateCompanionBuilder,
          (
            StockAlert,
            BaseReferences<_$AppDatabase, $StockAlertsTable, StockAlert>,
          ),
          StockAlert,
          PrefetchHooks Function()
        > {
  $$StockAlertsTableTableManager(_$AppDatabase db, $StockAlertsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockAlertsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StockAlertsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StockAlertsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> itemType = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double?> daysRemainingEst = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<String?> resolutionReason = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockAlertsCompanion(
                id: id,
                itemId: itemId,
                itemType: itemType,
                status: status,
                daysRemainingEst: daysRemainingEst,
                message: message,
                resolutionReason: resolutionReason,
                resolvedAt: resolvedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String itemId,
                required String itemType,
                Value<String> status = const Value.absent(),
                Value<double?> daysRemainingEst = const Value.absent(),
                required String message,
                Value<String?> resolutionReason = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockAlertsCompanion.insert(
                id: id,
                itemId: itemId,
                itemType: itemType,
                status: status,
                daysRemainingEst: daysRemainingEst,
                message: message,
                resolutionReason: resolutionReason,
                resolvedAt: resolvedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StockAlertsTable, StockAlert>(table),
                  BaseReferences<_$AppDatabase, $StockAlertsTable, StockAlert>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StockAlertsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StockAlertsTable,
      StockAlert,
      $$StockAlertsTableFilterComposer,
      $$StockAlertsTableOrderingComposer,
      $$StockAlertsTableAnnotationComposer,
      $$StockAlertsTableCreateCompanionBuilder,
      $$StockAlertsTableUpdateCompanionBuilder,
      (
        StockAlert,
        BaseReferences<_$AppDatabase, $StockAlertsTable, StockAlert>,
      ),
      StockAlert,
      PrefetchHooks Function()
    >;
typedef $$DailyContextsTableCreateCompanionBuilder =
    DailyContextsCompanion Function({
      required String id,
      required String dateIso,
      Value<String> weather,
      Value<bool> eveningSupervisorDiscount,
      Value<bool> isChurchEvent,
      Value<bool> isAnomaly,
      Value<String?> anomalyReason,
      Value<String?> labNote,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$DailyContextsTableUpdateCompanionBuilder =
    DailyContextsCompanion Function({
      Value<String> id,
      Value<String> dateIso,
      Value<String> weather,
      Value<bool> eveningSupervisorDiscount,
      Value<bool> isChurchEvent,
      Value<bool> isAnomaly,
      Value<String?> anomalyReason,
      Value<String?> labNote,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$DailyContextsTableFilterComposer
    extends Composer<_$AppDatabase, $DailyContextsTable> {
  $$DailyContextsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateIso => $composableBuilder(
    column: $table.dateIso,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get weather => $composableBuilder(
    column: $table.weather,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get eveningSupervisorDiscount => $composableBuilder(
    column: $table.eveningSupervisorDiscount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isChurchEvent => $composableBuilder(
    column: $table.isChurchEvent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAnomaly => $composableBuilder(
    column: $table.isAnomaly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anomalyReason => $composableBuilder(
    column: $table.anomalyReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labNote => $composableBuilder(
    column: $table.labNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailyContextsTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyContextsTable> {
  $$DailyContextsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateIso => $composableBuilder(
    column: $table.dateIso,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get weather => $composableBuilder(
    column: $table.weather,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get eveningSupervisorDiscount => $composableBuilder(
    column: $table.eveningSupervisorDiscount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isChurchEvent => $composableBuilder(
    column: $table.isChurchEvent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAnomaly => $composableBuilder(
    column: $table.isAnomaly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anomalyReason => $composableBuilder(
    column: $table.anomalyReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labNote => $composableBuilder(
    column: $table.labNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyContextsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyContextsTable> {
  $$DailyContextsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get dateIso =>
      $composableBuilder(column: $table.dateIso, builder: (column) => column);

  GeneratedColumn<String> get weather =>
      $composableBuilder(column: $table.weather, builder: (column) => column);

  GeneratedColumn<bool> get eveningSupervisorDiscount => $composableBuilder(
    column: $table.eveningSupervisorDiscount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isChurchEvent => $composableBuilder(
    column: $table.isChurchEvent,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isAnomaly =>
      $composableBuilder(column: $table.isAnomaly, builder: (column) => column);

  GeneratedColumn<String> get anomalyReason => $composableBuilder(
    column: $table.anomalyReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get labNote =>
      $composableBuilder(column: $table.labNote, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DailyContextsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyContextsTable,
          DailyContext,
          $$DailyContextsTableFilterComposer,
          $$DailyContextsTableOrderingComposer,
          $$DailyContextsTableAnnotationComposer,
          $$DailyContextsTableCreateCompanionBuilder,
          $$DailyContextsTableUpdateCompanionBuilder,
          (
            DailyContext,
            BaseReferences<_$AppDatabase, $DailyContextsTable, DailyContext>,
          ),
          DailyContext,
          PrefetchHooks Function()
        > {
  $$DailyContextsTableTableManager(_$AppDatabase db, $DailyContextsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyContextsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyContextsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyContextsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> dateIso = const Value.absent(),
                Value<String> weather = const Value.absent(),
                Value<bool> eveningSupervisorDiscount = const Value.absent(),
                Value<bool> isChurchEvent = const Value.absent(),
                Value<bool> isAnomaly = const Value.absent(),
                Value<String?> anomalyReason = const Value.absent(),
                Value<String?> labNote = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyContextsCompanion(
                id: id,
                dateIso: dateIso,
                weather: weather,
                eveningSupervisorDiscount: eveningSupervisorDiscount,
                isChurchEvent: isChurchEvent,
                isAnomaly: isAnomaly,
                anomalyReason: anomalyReason,
                labNote: labNote,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String dateIso,
                Value<String> weather = const Value.absent(),
                Value<bool> eveningSupervisorDiscount = const Value.absent(),
                Value<bool> isChurchEvent = const Value.absent(),
                Value<bool> isAnomaly = const Value.absent(),
                Value<String?> anomalyReason = const Value.absent(),
                Value<String?> labNote = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyContextsCompanion.insert(
                id: id,
                dateIso: dateIso,
                weather: weather,
                eveningSupervisorDiscount: eveningSupervisorDiscount,
                isChurchEvent: isChurchEvent,
                isAnomaly: isAnomaly,
                anomalyReason: anomalyReason,
                labNote: labNote,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyContextsTable, DailyContext>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DailyContextsTable,
                    DailyContext
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailyContextsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyContextsTable,
      DailyContext,
      $$DailyContextsTableFilterComposer,
      $$DailyContextsTableOrderingComposer,
      $$DailyContextsTableAnnotationComposer,
      $$DailyContextsTableCreateCompanionBuilder,
      $$DailyContextsTableUpdateCompanionBuilder,
      (
        DailyContext,
        BaseReferences<_$AppDatabase, $DailyContextsTable, DailyContext>,
      ),
      DailyContext,
      PrefetchHooks Function()
    >;
typedef $$IndustrialPerdaEntriesTableCreateCompanionBuilder =
    IndustrialPerdaEntriesCompanion Function({
      required String id,
      Value<String?> catalogId,
      Value<String?> breadBatchId,
      Value<String> barcode,
      required String name,
      Value<String> brand,
      required int quantity,
      Value<String> cause,
      Value<String?> expiryDate,
      required String loggedDate,
      Value<String?> notes,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$IndustrialPerdaEntriesTableUpdateCompanionBuilder =
    IndustrialPerdaEntriesCompanion Function({
      Value<String> id,
      Value<String?> catalogId,
      Value<String?> breadBatchId,
      Value<String> barcode,
      Value<String> name,
      Value<String> brand,
      Value<int> quantity,
      Value<String> cause,
      Value<String?> expiryDate,
      Value<String> loggedDate,
      Value<String?> notes,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$IndustrialPerdaEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $IndustrialPerdaEntriesTable> {
  $$IndustrialPerdaEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get catalogId => $composableBuilder(
    column: $table.catalogId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get breadBatchId => $composableBuilder(
    column: $table.breadBatchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cause => $composableBuilder(
    column: $table.cause,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IndustrialPerdaEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $IndustrialPerdaEntriesTable> {
  $$IndustrialPerdaEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get catalogId => $composableBuilder(
    column: $table.catalogId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get breadBatchId => $composableBuilder(
    column: $table.breadBatchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cause => $composableBuilder(
    column: $table.cause,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IndustrialPerdaEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $IndustrialPerdaEntriesTable> {
  $$IndustrialPerdaEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get catalogId =>
      $composableBuilder(column: $table.catalogId, builder: (column) => column);

  GeneratedColumn<String> get breadBatchId => $composableBuilder(
    column: $table.breadBatchId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get cause =>
      $composableBuilder(column: $table.cause, builder: (column) => column);

  GeneratedColumn<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$IndustrialPerdaEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IndustrialPerdaEntriesTable,
          IndustrialPerdaEntry,
          $$IndustrialPerdaEntriesTableFilterComposer,
          $$IndustrialPerdaEntriesTableOrderingComposer,
          $$IndustrialPerdaEntriesTableAnnotationComposer,
          $$IndustrialPerdaEntriesTableCreateCompanionBuilder,
          $$IndustrialPerdaEntriesTableUpdateCompanionBuilder,
          (
            IndustrialPerdaEntry,
            BaseReferences<
              _$AppDatabase,
              $IndustrialPerdaEntriesTable,
              IndustrialPerdaEntry
            >,
          ),
          IndustrialPerdaEntry,
          PrefetchHooks Function()
        > {
  $$IndustrialPerdaEntriesTableTableManager(
    _$AppDatabase db,
    $IndustrialPerdaEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndustrialPerdaEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$IndustrialPerdaEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$IndustrialPerdaEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> catalogId = const Value.absent(),
                Value<String?> breadBatchId = const Value.absent(),
                Value<String> barcode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> brand = const Value.absent(),
                Value<int> quantity = const Value.absent(),
                Value<String> cause = const Value.absent(),
                Value<String?> expiryDate = const Value.absent(),
                Value<String> loggedDate = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndustrialPerdaEntriesCompanion(
                id: id,
                catalogId: catalogId,
                breadBatchId: breadBatchId,
                barcode: barcode,
                name: name,
                brand: brand,
                quantity: quantity,
                cause: cause,
                expiryDate: expiryDate,
                loggedDate: loggedDate,
                notes: notes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> catalogId = const Value.absent(),
                Value<String?> breadBatchId = const Value.absent(),
                Value<String> barcode = const Value.absent(),
                required String name,
                Value<String> brand = const Value.absent(),
                required int quantity,
                Value<String> cause = const Value.absent(),
                Value<String?> expiryDate = const Value.absent(),
                required String loggedDate,
                Value<String?> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndustrialPerdaEntriesCompanion.insert(
                id: id,
                catalogId: catalogId,
                breadBatchId: breadBatchId,
                barcode: barcode,
                name: name,
                brand: brand,
                quantity: quantity,
                cause: cause,
                expiryDate: expiryDate,
                loggedDate: loggedDate,
                notes: notes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $IndustrialPerdaEntriesTable,
                    IndustrialPerdaEntry
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $IndustrialPerdaEntriesTable,
                    IndustrialPerdaEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IndustrialPerdaEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IndustrialPerdaEntriesTable,
      IndustrialPerdaEntry,
      $$IndustrialPerdaEntriesTableFilterComposer,
      $$IndustrialPerdaEntriesTableOrderingComposer,
      $$IndustrialPerdaEntriesTableAnnotationComposer,
      $$IndustrialPerdaEntriesTableCreateCompanionBuilder,
      $$IndustrialPerdaEntriesTableUpdateCompanionBuilder,
      (
        IndustrialPerdaEntry,
        BaseReferences<
          _$AppDatabase,
          $IndustrialPerdaEntriesTable,
          IndustrialPerdaEntry
        >,
      ),
      IndustrialPerdaEntry,
      PrefetchHooks Function()
    >;
typedef $$InventoryAuditsTableCreateCompanionBuilder =
    InventoryAuditsCompanion Function({
      required String id,
      required String auditDate,
      required String itemType,
      required String itemId,
      required String itemName,
      required double previousQty,
      required double countedQty,
      required double differenceQty,
      Value<String?> notes,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$InventoryAuditsTableUpdateCompanionBuilder =
    InventoryAuditsCompanion Function({
      Value<String> id,
      Value<String> auditDate,
      Value<String> itemType,
      Value<String> itemId,
      Value<String> itemName,
      Value<double> previousQty,
      Value<double> countedQty,
      Value<double> differenceQty,
      Value<String?> notes,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$InventoryAuditsTableFilterComposer
    extends Composer<_$AppDatabase, $InventoryAuditsTable> {
  $$InventoryAuditsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get auditDate => $composableBuilder(
    column: $table.auditDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get previousQty => $composableBuilder(
    column: $table.previousQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get countedQty => $composableBuilder(
    column: $table.countedQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get differenceQty => $composableBuilder(
    column: $table.differenceQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$InventoryAuditsTableOrderingComposer
    extends Composer<_$AppDatabase, $InventoryAuditsTable> {
  $$InventoryAuditsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get auditDate => $composableBuilder(
    column: $table.auditDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get previousQty => $composableBuilder(
    column: $table.previousQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get countedQty => $composableBuilder(
    column: $table.countedQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get differenceQty => $composableBuilder(
    column: $table.differenceQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InventoryAuditsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InventoryAuditsTable> {
  $$InventoryAuditsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get auditDate =>
      $composableBuilder(column: $table.auditDate, builder: (column) => column);

  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get itemName =>
      $composableBuilder(column: $table.itemName, builder: (column) => column);

  GeneratedColumn<double> get previousQty => $composableBuilder(
    column: $table.previousQty,
    builder: (column) => column,
  );

  GeneratedColumn<double> get countedQty => $composableBuilder(
    column: $table.countedQty,
    builder: (column) => column,
  );

  GeneratedColumn<double> get differenceQty => $composableBuilder(
    column: $table.differenceQty,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$InventoryAuditsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InventoryAuditsTable,
          InventoryAudit,
          $$InventoryAuditsTableFilterComposer,
          $$InventoryAuditsTableOrderingComposer,
          $$InventoryAuditsTableAnnotationComposer,
          $$InventoryAuditsTableCreateCompanionBuilder,
          $$InventoryAuditsTableUpdateCompanionBuilder,
          (
            InventoryAudit,
            BaseReferences<
              _$AppDatabase,
              $InventoryAuditsTable,
              InventoryAudit
            >,
          ),
          InventoryAudit,
          PrefetchHooks Function()
        > {
  $$InventoryAuditsTableTableManager(
    _$AppDatabase db,
    $InventoryAuditsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoryAuditsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InventoryAuditsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InventoryAuditsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> auditDate = const Value.absent(),
                Value<String> itemType = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> itemName = const Value.absent(),
                Value<double> previousQty = const Value.absent(),
                Value<double> countedQty = const Value.absent(),
                Value<double> differenceQty = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoryAuditsCompanion(
                id: id,
                auditDate: auditDate,
                itemType: itemType,
                itemId: itemId,
                itemName: itemName,
                previousQty: previousQty,
                countedQty: countedQty,
                differenceQty: differenceQty,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String auditDate,
                required String itemType,
                required String itemId,
                required String itemName,
                required double previousQty,
                required double countedQty,
                required double differenceQty,
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoryAuditsCompanion.insert(
                id: id,
                auditDate: auditDate,
                itemType: itemType,
                itemId: itemId,
                itemName: itemName,
                previousQty: previousQty,
                countedQty: countedQty,
                differenceQty: differenceQty,
                notes: notes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InventoryAuditsTable, InventoryAudit>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $InventoryAuditsTable,
                    InventoryAudit
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$InventoryAuditsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InventoryAuditsTable,
      InventoryAudit,
      $$InventoryAuditsTableFilterComposer,
      $$InventoryAuditsTableOrderingComposer,
      $$InventoryAuditsTableAnnotationComposer,
      $$InventoryAuditsTableCreateCompanionBuilder,
      $$InventoryAuditsTableUpdateCompanionBuilder,
      (
        InventoryAudit,
        BaseReferences<_$AppDatabase, $InventoryAuditsTable, InventoryAudit>,
      ),
      InventoryAudit,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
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
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSetting>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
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
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $$FreezerBagConsumptionLogsTableCreateCompanionBuilder =
    FreezerBagConsumptionLogsCompanion Function({
      required String id,
      required String productId,
      Value<String> sourceFreezer,
      required int bagsConsumed,
      Value<String> reason,
      required String consumedDate,
      Value<String?> openPackageId,
      Value<String?> cdReceiptId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$FreezerBagConsumptionLogsTableUpdateCompanionBuilder =
    FreezerBagConsumptionLogsCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<String> sourceFreezer,
      Value<int> bagsConsumed,
      Value<String> reason,
      Value<String> consumedDate,
      Value<String?> openPackageId,
      Value<String?> cdReceiptId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$FreezerBagConsumptionLogsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $FreezerBagConsumptionLogsTable,
          FreezerBagConsumptionLog
        > {
  $$FreezerBagConsumptionLogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ProductsTable _productIdTable(_$AppDatabase db) => db.products
      .createAlias('freezer_bag_consumption_logs__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FreezerBagConsumptionLogsTableFilterComposer
    extends Composer<_$AppDatabase, $FreezerBagConsumptionLogsTable> {
  $$FreezerBagConsumptionLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceFreezer => $composableBuilder(
    column: $table.sourceFreezer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bagsConsumed => $composableBuilder(
    column: $table.bagsConsumed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get consumedDate => $composableBuilder(
    column: $table.consumedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get openPackageId => $composableBuilder(
    column: $table.openPackageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cdReceiptId => $composableBuilder(
    column: $table.cdReceiptId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ProductsTableFilterComposer get productId {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FreezerBagConsumptionLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $FreezerBagConsumptionLogsTable> {
  $$FreezerBagConsumptionLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceFreezer => $composableBuilder(
    column: $table.sourceFreezer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bagsConsumed => $composableBuilder(
    column: $table.bagsConsumed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get consumedDate => $composableBuilder(
    column: $table.consumedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openPackageId => $composableBuilder(
    column: $table.openPackageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cdReceiptId => $composableBuilder(
    column: $table.cdReceiptId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProductsTableOrderingComposer get productId {
    final $$ProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableOrderingComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FreezerBagConsumptionLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FreezerBagConsumptionLogsTable> {
  $$FreezerBagConsumptionLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceFreezer => $composableBuilder(
    column: $table.sourceFreezer,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bagsConsumed => $composableBuilder(
    column: $table.bagsConsumed,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get consumedDate => $composableBuilder(
    column: $table.consumedDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get openPackageId => $composableBuilder(
    column: $table.openPackageId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cdReceiptId => $composableBuilder(
    column: $table.cdReceiptId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ProductsTableAnnotationComposer get productId {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FreezerBagConsumptionLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FreezerBagConsumptionLogsTable,
          FreezerBagConsumptionLog,
          $$FreezerBagConsumptionLogsTableFilterComposer,
          $$FreezerBagConsumptionLogsTableOrderingComposer,
          $$FreezerBagConsumptionLogsTableAnnotationComposer,
          $$FreezerBagConsumptionLogsTableCreateCompanionBuilder,
          $$FreezerBagConsumptionLogsTableUpdateCompanionBuilder,
          (
            FreezerBagConsumptionLog,
            $$FreezerBagConsumptionLogsTableReferences,
          ),
          FreezerBagConsumptionLog,
          PrefetchHooks Function({bool productId})
        > {
  $$FreezerBagConsumptionLogsTableTableManager(
    _$AppDatabase db,
    $FreezerBagConsumptionLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FreezerBagConsumptionLogsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$FreezerBagConsumptionLogsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$FreezerBagConsumptionLogsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> sourceFreezer = const Value.absent(),
                Value<int> bagsConsumed = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String> consumedDate = const Value.absent(),
                Value<String?> openPackageId = const Value.absent(),
                Value<String?> cdReceiptId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FreezerBagConsumptionLogsCompanion(
                id: id,
                productId: productId,
                sourceFreezer: sourceFreezer,
                bagsConsumed: bagsConsumed,
                reason: reason,
                consumedDate: consumedDate,
                openPackageId: openPackageId,
                cdReceiptId: cdReceiptId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                Value<String> sourceFreezer = const Value.absent(),
                required int bagsConsumed,
                Value<String> reason = const Value.absent(),
                required String consumedDate,
                Value<String?> openPackageId = const Value.absent(),
                Value<String?> cdReceiptId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FreezerBagConsumptionLogsCompanion.insert(
                id: id,
                productId: productId,
                sourceFreezer: sourceFreezer,
                bagsConsumed: bagsConsumed,
                reason: reason,
                consumedDate: consumedDate,
                openPackageId: openPackageId,
                cdReceiptId: cdReceiptId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $FreezerBagConsumptionLogsTable,
                    FreezerBagConsumptionLog
                  >(table),
                  $$FreezerBagConsumptionLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false}) {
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
                    if (productId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.productId,
                                referencedTable:
                                    $$FreezerBagConsumptionLogsTableReferences
                                        ._productIdTable(db),
                                referencedColumn:
                                    $$FreezerBagConsumptionLogsTableReferences
                                        ._productIdTable(db)
                                        .id,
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

typedef $$FreezerBagConsumptionLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FreezerBagConsumptionLogsTable,
      FreezerBagConsumptionLog,
      $$FreezerBagConsumptionLogsTableFilterComposer,
      $$FreezerBagConsumptionLogsTableOrderingComposer,
      $$FreezerBagConsumptionLogsTableAnnotationComposer,
      $$FreezerBagConsumptionLogsTableCreateCompanionBuilder,
      $$FreezerBagConsumptionLogsTableUpdateCompanionBuilder,
      (FreezerBagConsumptionLog, $$FreezerBagConsumptionLogsTableReferences),
      FreezerBagConsumptionLog,
      PrefetchHooks Function({bool productId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db, _db.products);
  $$CdReceiptsTableTableManager get cdReceipts =>
      $$CdReceiptsTableTableManager(_db, _db.cdReceipts);
  $$OpenPackagesTableTableManager get openPackages =>
      $$OpenPackagesTableTableManager(_db, _db.openPackages);
  $$ConsumablesTableTableManager get consumables =>
      $$ConsumablesTableTableManager(_db, _db.consumables);
  $$ConsumableOpenLogsTableTableManager get consumableOpenLogs =>
      $$ConsumableOpenLogsTableTableManager(_db, _db.consumableOpenLogs);
  $$BakingSessionsTableTableManager get bakingSessions =>
      $$BakingSessionsTableTableManager(_db, _db.bakingSessions);
  $$FornadaEntriesTableTableManager get fornadaEntries =>
      $$FornadaEntriesTableTableManager(_db, _db.fornadaEntries);
  $$PerdaEntriesTableTableManager get perdaEntries =>
      $$PerdaEntriesTableTableManager(_db, _db.perdaEntries);
  $$IndustrialCatalogTableTableManager get industrialCatalog =>
      $$IndustrialCatalogTableTableManager(_db, _db.industrialCatalog);
  $$IndustrialBreadsTableTableManager get industrialBreads =>
      $$IndustrialBreadsTableTableManager(_db, _db.industrialBreads);
  $$CleaningTasksTableTableManager get cleaningTasks =>
      $$CleaningTasksTableTableManager(_db, _db.cleaningTasks);
  $$CleaningLogsTableTableManager get cleaningLogs =>
      $$CleaningLogsTableTableManager(_db, _db.cleaningLogs);
  $$StockAlertsTableTableManager get stockAlerts =>
      $$StockAlertsTableTableManager(_db, _db.stockAlerts);
  $$DailyContextsTableTableManager get dailyContexts =>
      $$DailyContextsTableTableManager(_db, _db.dailyContexts);
  $$IndustrialPerdaEntriesTableTableManager get industrialPerdaEntries =>
      $$IndustrialPerdaEntriesTableTableManager(
        _db,
        _db.industrialPerdaEntries,
      );
  $$InventoryAuditsTableTableManager get inventoryAudits =>
      $$InventoryAuditsTableTableManager(_db, _db.inventoryAudits);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$FreezerBagConsumptionLogsTableTableManager get freezerBagConsumptionLogs =>
      $$FreezerBagConsumptionLogsTableTableManager(
        _db,
        _db.freezerBagConsumptionLogs,
      );
}
