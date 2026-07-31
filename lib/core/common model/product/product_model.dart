// lib/core/common model/product/product_model.dart
// ✅ COMPLETE FIXED VERSION - ALL 120+ FIELDS + STOCK/PARSE FIXES
// Handles Excel string→number, sellerId variants, name_lower fallback
import 'dart:convert';
import 'package:sadhana_cart/core/common model/product/size_variant.dart';
import 'package:sadhana_cart/core/helper/avoid_null_values.dart';

class ProductModel {
  // COMMON FIELDS
  final String? productid;
  final String? name;
  final String? name_lower;
  final String? description;
  final String? category;
  final String? subcategory;
  final String? basesku;
  final String? brand;
  final num? price;
  final num? offerprice;
  final int? stock;
  final List<String>? images;

  // SELLER variants (Excel chaos)
  final String? sellerid;
  final String? sellerID;
  final String? sellerId;

  final List<SizeVariant>? sizevariants;
  final String? timestamp;
  final String? date;
  final List<String>? searchkeywords;

  // FASHION / CLOTHING
  final String? material;
  final String? fit;
  final String? pattern;
  final String? sleevetype;
  final String? careinstruction;
  final List<String>? sizeoptions;
  final String? hsncode;
  final String? weight;
  final String? length;
  final String? width;
  final String? height;
  final String? fittype;
  final String? gender;
  final String? necktype;
  final String? occasion;
  final String? stitchtype;
  final String? vendor;
  final String? variantsku;
  final String? closuretype;
  final String? embroiderystyle;
  final String? lining;
  final String? model;
  final String? neckstyle;
  final String? padtype;
  final String? pockets;
  final String? printtype;
  final String? productlength;
  final String? producttype;
  final String? risestyle;
  final String? sidetype;
  final String? sleeve;
  final String? sleevestyle;
  final String? slittype;
  final String? specialfeatures;
  final String? straptype;
  final String? style;
  final String? transparent;
  final String? type;
  final String? worktype;
  final String? blouseavailability;
  final String? patterncoverage;
  final String? age;
  final String? agegroup;
  final String? waiststyle;

  // MOBILE
  final String? mobilecolor;
  final String? ram;
  final String? storage;
  final String? battery;
  final String? camera;
  final String? processor;
  final String? display;
  final String? os;
  final String? connectivity;
  final String? warranty;
  final String? color;
  final String? designoptions;

  // ELECTRONICS
  final String? resolution;
  final String? displaytype;
  final String? smartfeatures;
  final String? energyrating;
  final String? powerconsumption;
  final DateTime? expdate;
  final String? mfgdate;
  final String? highlight;
  final String? otherhighlights;

  // JEWELLERY
  final String? jewellerymaterial;
  final String? purity;
  final String? jewelleryweight;
  final String? jewellerycolor;
  final String? jewellerysize;
  final String? gemstone;
  final String? certification;

  // BOOK
  final String? title;
  final String? author;
  final String? publisher;
  final String? edition;
  final String? language;
  final String? isbn;
  final String? binding;
  final String? genre;

  // HOME & KITCHEN
  final String? framematerial;
  final String? mountingtype;

  // BEAUTY
  final String? shadecolor;
  final String? beautytype;
  final List<String>? ingredients;
  final String? skinhairtype;
  final String? beautyweightvolume;
  final String? beautyexpirydate;
  final String? dermatologicallytested;

  // FURNITURE
  final String? dimension;
  final String? weightcapacity;
  final String? assembly;
  final String? roomtype;

  // GROCERY
  final String? weightvolume;
  final String? quantity;
  final String? organic;
  final String? expirydate;
  final String? storageinstruction;
  final String? dietarypreference;

  // LAPTOP
  final String? graphics;
  final String? screensize;
  final String? operatingsystem;
  final String? port;

  // FOOTWEAR
  final String? footwearmaterial;
  final String? footweartype;
  final String? shoesize;
  final String? heelheight;
  final String? solematerial;
  final String? toeshape;
  final double? rating;        // ✅ ADDED
  final int? discount;
  final String? pickup_location; // ✅ ADDED


  ProductModel({
    this.productid,
    this.name,
    this.name_lower,
    this.description,
    this.category,
    this.subcategory,
    this.basesku,
    this.brand,
    this.price,
    this.offerprice,
    this.stock,
    this.images,
    this.sellerid,
    this.sellerID,
    this.sellerId,
    this.sizevariants,
    this.timestamp,
    this.date,
    this.searchkeywords,
    this.material,
    this.fit,
    this.pattern,
    this.sleevetype,
    this.careinstruction,
    this.sizeoptions,
    this.hsncode,
    this.weight,
    this.length,
    this.width,
    this.height,
    this.fittype,
    this.gender,
    this.necktype,
    this.occasion,
    this.stitchtype,
    this.vendor,
    this.variantsku,
    this.closuretype,
    this.embroiderystyle,
    this.lining,
    this.model,
    this.neckstyle,
    this.padtype,
    this.pockets,
    this.printtype,
    this.productlength,
    this.producttype,
    this.risestyle,
    this.sidetype,
    this.sleeve,
    this.sleevestyle,
    this.slittype,
    this.specialfeatures,
    this.straptype,
    this.style,
    this.transparent,
    this.type,
    this.worktype,
    this.blouseavailability,
    this.patterncoverage,
    this.age,
    this.agegroup,
    this.waiststyle,
    this.mobilecolor,
    this.ram,
    this.storage,
    this.battery,
    this.camera,
    this.processor,
    this.display,
    this.os,
    this.connectivity,
    this.warranty,
    this.color,
    this.designoptions,
    this.resolution,
    this.displaytype,
    this.smartfeatures,
    this.energyrating,
    this.powerconsumption,
    this.expdate,
    this.mfgdate,
    this.highlight,
    this.otherhighlights,
    this.jewellerymaterial,
    this.purity,
    this.jewelleryweight,
    this.jewellerycolor,
    this.jewellerysize,
    this.gemstone,
    this.certification,
    this.title,
    this.author,
    this.publisher,
    this.edition,
    this.language,
    this.isbn,
    this.binding,
    this.genre,
    this.framematerial,
    this.mountingtype,
    this.shadecolor,
    this.beautytype,
    this.ingredients,
    this.skinhairtype,
    this.beautyweightvolume,
    this.beautyexpirydate,
    this.dermatologicallytested,
    this.dimension,
    this.weightcapacity,
    this.assembly,
    this.roomtype,
    this.weightvolume,
    this.quantity,
    this.organic,
    this.expirydate,
    this.storageinstruction,
    this.dietarypreference,
    this.graphics,
    this.screensize,
    this.operatingsystem,
    this.port,
    this.footwearmaterial,
    this.footweartype,
    this.shoesize,
    this.heelheight,
    this.solematerial,
    this.toeshape,
    this.discount,
    this.rating,
    this.pickup_location,

  });

  // ✅ FIXED toMap - Normalizes sellerId + name_lower
  Map<String, dynamic> toMap() {
    return {
      'productid': productid,
      'name': name,
      'name_lower': name_lower ?? name?.toLowerCase(),
      'description': description,
      'category': category,
      'subcategory': subcategory,
      'basesku': basesku,
      'brand': brand,
      'price': price,
      'offerprice': offerprice,
      'stock': stock,
      'images': images,
      // ✅ ONE sellerId field (Excel sends 3 variants)
      'sellerId': sellerId ?? sellerID ?? sellerid,
      'sizevariants': sizevariants?.map((x) => x.toMap()).toList(),
      'timestamp': timestamp,
      'date': date,
      'searchkeywords': searchkeywords,
      'material': material,
      'fit': fit,
      'pattern': pattern,
      'sleevetype': sleevetype,
      'careinstruction': careinstruction,
      'sizeoptions': sizeoptions,
      'hsncode': hsncode,
      'weight': weight,
      'length': length,
      'width': width,
      'height': height,
      'fittype': fittype,
      'gender': gender,
      'necktype': necktype,
      'occasion': occasion,
      'stitchtype': stitchtype,
      'vendor': vendor,
      'variantsku': variantsku,
      'closuretype': closuretype,
      'embroiderystyle': embroiderystyle,
      'lining': lining,
      'model': model,
      'neckstyle': neckstyle,
      'padtype': padtype,
      'pockets': pockets,
      'printtype': printtype,
      'productlength': productlength,
      'producttype': producttype,
      'risestyle': risestyle,
      'sidetype': sidetype,
      'sleeve': sleeve,
      'sleevestyle': sleevestyle,
      'slittype': slittype,
      'specialfeatures': specialfeatures,
      'straptype': straptype,
      'style': style,
      'transparent': transparent,
      'type': type,
      'worktype': worktype,
      'blouseavailability': blouseavailability,
      'patterncoverage': patterncoverage,
      'age': age,
      'agegroup': agegroup,
      'waiststyle': waiststyle,
      'mobilecolor': mobilecolor,
      'ram': ram,
      'storage': storage,
      'battery': battery,
      'camera': camera,
      'processor': processor,
      'display': display,
      'os': os,
      'connectivity': connectivity,
      'warranty': warranty,
      'color': color,
      'designoptions': designoptions,
      'resolution': resolution,
      'displaytype': displaytype,
      'smartfeatures': smartfeatures,
      'energyrating': energyrating,
      'powerconsumption': powerconsumption,
      'expdate': expdate?.millisecondsSinceEpoch,
      'mfgdate': mfgdate,
      'highlight': highlight,
      'otherhighlights': otherhighlights,
      'jewellerymaterial': jewellerymaterial,
      'purity': purity,
      'jewelleryweight': jewelleryweight,
      'jewellerycolor': jewellerycolor,
      'jewellerysize': jewellerysize,
      'gemstone': gemstone,
      'certification': certification,
      'title': title,
      'author': author,
      'publisher': publisher,
      'edition': edition,
      'language': language,
      'isbn': isbn,
      'binding': binding,
      'genre': genre,
      'framematerial': framematerial,
      'mountingtype': mountingtype,
      'shadecolor': shadecolor,
      'beautytype': beautytype,
      'ingredients': ingredients,
      'skinhairtype': skinhairtype,
      'beautyweightvolume': beautyweightvolume,
      'beautyexpirydate': beautyexpirydate,
      'dermatologicallytested': dermatologicallytested,
      'dimension': dimension,
      'weightcapacity': weightcapacity,
      'assembly': assembly,
      'roomtype': roomtype,
      'weightvolume': weightvolume,
      'quantity': quantity,
      'organic': organic,
      'expirydate': expirydate,
      'storageinstruction': storageinstruction,
      'dietarypreference': dietarypreference,
      'graphics': graphics,
      'screensize': screensize,
      'operatingsystem': operatingsystem,
      'port': port,
      'footwearmaterial': footwearmaterial,
      'footweartype': footweartype,
      'shoesize': shoesize,
      'heelheight': heelheight,
      'solematerial': solematerial,
      'toeshape': toeshape,
      'rating': rating,      // ✅ ADDED
      'discount': discount,  // ✅ ADDED
      'pickup_location': pickup_location, // ✅ ADDED
    };
  }

  // 🔥 COMPLETE FIXED fromMap - Handles ALL Excel parsing issues
  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      productid: (map['productId'] ?? map['productid'])?.toString(),
      name: map['name']?.toString(),
      // ✅ name_lower fallback (explicit to avoid analyzer warning)
      name_lower: map['name_lower'] != null
          ? map['name_lower'].toString()
          : (map['name'] != null ? map['name'].toString().toLowerCase() : null),
      description: map['description']?.toString(),
      category: map['category'] is Map
          ? map['category']['category']
          ?.toString()
          .trim()
          .toLowerCase()
          : map['category']
          ?.toString()
          .trim()
          .toLowerCase(),

      subcategory: map['category'] is Map
          ? map['category']['subcategory']
          ?.toString()
          .trim()
          .toLowerCase()
          : map['subcategory']
          ?.toString()
          .trim()
          .toLowerCase(),

      basesku: map['basesku']?.toString(),
      brand: map['brand']?.toString() ?? map['Brand']?.toString() ?? map['brand_name']?.toString() ?? map['BrandName']?.toString() ?? map['brand ']?.toString() ?? map['Brand ']?.toString(),

      // 🔥 STOCK FIX: "10" → 10, null → 0
      stock: _parseInt(map['stock']),

      // 🔥 PRICE FIX: "299.99" → 299.99
      price: _parseNum(map['price']),
      offerprice: _parseNum(map['offerprice']),

      images: _parseStringList(map['images']),
      searchkeywords: _parseStringList(map['searchkeywords']),

      // ✅ SELLER: Read all 3 variants
      sellerid: map['sellerid']?.toString(),
      sellerID: map['sellerID']?.toString(),
      sellerId: map['sellerId']?.toString() ?? map['sellerID']?.toString() ?? map['sellerid']?.toString(),

      sizevariants: (map['sizevariants'] is List)
          ? (map['sizevariants'] as List)
              .map((x) {
                try {
                  if (x is Map<String, dynamic>) return SizeVariant.fromMap(x);
                  if (x is Map) return SizeVariant.fromMap(Map<String, dynamic>.from(x));
                  return null;
                } catch (e) {
                  return null;
                }
              })
              .whereType<SizeVariant>()
              .toList()
          : null,

      timestamp: map['timestamp']?.toString(),
      date: map['date']?.toString(),

      // FASHION/CLOTHING (ALL fields)
      material: map['material']?.toString(),
      fit: map['fit']?.toString(),
      pattern: map['pattern']?.toString(),
      sleevetype: map['sleevetype']?.toString(),
      careinstruction: map['careinstruction']?.toString(),
      sizeoptions: _parseStringList(map['sizeoptions']),
      hsncode: map['hsncode']?.toString(),
      weight: map['weight']?.toString(),
      length: map['length']?.toString(),
      width: map['width']?.toString(),
      height: map['height']?.toString(),
      fittype: map['fittype']?.toString(),
      gender: map['gender']?.toString() ?? map['Gender']?.toString() ?? map['gender ']?.toString() ?? map['Gender ']?.toString(),
      necktype: map['necktype']?.toString(),
      occasion: map['occasion']?.toString(),
      stitchtype: map['stitchtype']?.toString(),
      vendor: map['vendor']?.toString(),
      variantsku: map['variantsku']?.toString(),
      closuretype: map['closuretype']?.toString(),
      embroiderystyle: map['embroiderystyle']?.toString(),
      lining: map['lining']?.toString(),
      model: map['model']?.toString(),
      neckstyle: map['neckstyle']?.toString(),
      padtype: map['padtype']?.toString(),
      pockets: map['pockets']?.toString(),
      printtype: map['printtype']?.toString(),
      productlength: map['productlength']?.toString(),
      producttype: map['producttype']?.toString(),
      risestyle: map['risestyle']?.toString(),
      sidetype: map['sidetype']?.toString(),
      sleeve: map['sleeve']?.toString(),
      sleevestyle: map['sleevestyle']?.toString(),
      slittype: map['slittype']?.toString(),
      specialfeatures: map['specialfeatures']?.toString(),
      straptype: map['straptype']?.toString(),
      style: map['style']?.toString(),
      transparent: map['transparent']?.toString(),
      type: map['type']?.toString(),
      worktype: map['worktype']?.toString(),
      blouseavailability: map['blouseavailability']?.toString(),
      patterncoverage: map['patterncoverage']?.toString(),
      age: map['age']?.toString(),
      agegroup: map['agegroup']?.toString(),
      waiststyle: map['waiststyle']?.toString(),

      // MOBILE
      mobilecolor: map['mobilecolor']?.toString(),
      ram: map['ram']?.toString(),
      storage: map['storage']?.toString(),
      battery: map['battery']?.toString(),
      camera: map['camera']?.toString(),
      processor: map['processor']?.toString(),
      display: map['display']?.toString(),
      os: map['os']?.toString(),
      connectivity: map['connectivity']?.toString(),
      warranty: map['warranty']?.toString(),
      color: map['color']?.toString(),
      designoptions: map['designoptions']?.toString(),

      // ELECTRONICS
      resolution: map['resolution']?.toString(),
      displaytype: map['displaytype']?.toString(),
      smartfeatures: map['smartfeatures']?.toString(),
      energyrating: map['energyrating']?.toString(),
      powerconsumption: map['powerconsumption']?.toString(),
      expdate: map['expdate'] is int
          ? DateTime.fromMillisecondsSinceEpoch(map['expdate'])
          : DateTime.tryParse(map['expdate']?.toString() ?? ''),
      mfgdate: map['mfgdate']?.toString(),
      highlight: map['highlight']?.toString(),
      otherhighlights: map['otherhighlights']?.toString(),

      // JEWELLERY
      jewellerymaterial: map['jewellerymaterial']?.toString(),
      purity: map['purity']?.toString(),
      jewelleryweight: map['jewelleryweight']?.toString(),
      jewellerycolor: map['jewellerycolor']?.toString(),
      jewellerysize: map['jewellerysize']?.toString(),
      gemstone: map['gemstone']?.toString(),
      certification: map['certification']?.toString(),

      // BOOK
      title: map['title']?.toString(),
      author: map['author']?.toString(),
      publisher: map['publisher']?.toString(),
      edition: map['edition']?.toString(),
      language: map['language']?.toString(),
      isbn: map['isbn']?.toString(),
      binding: map['binding']?.toString(),
      genre: map['genre']?.toString(),

      // HOME & KITCHEN
      framematerial: map['framematerial']?.toString(),
      mountingtype: map['mountingtype']?.toString(),

      // BEAUTY
      shadecolor: map['shadecolor']?.toString(),
      beautytype: map['beautytype']?.toString(),
      ingredients: _parseStringList(map['ingredients']),
      skinhairtype: map['skinhairtype']?.toString(),
      beautyweightvolume: map['beautyweightvolume']?.toString(),
      beautyexpirydate: map['beautyexpirydate']?.toString(),
      dermatologicallytested: map['dermatologicallytested']?.toString(),

      // FURNITURE
      dimension: map['dimension']?.toString(),
      weightcapacity: map['weightcapacity']?.toString(),
      assembly: map['assembly']?.toString(),
      roomtype: map['roomtype']?.toString(),

      // GROCERY
      weightvolume: map['weightvolume']?.toString(),
      quantity: map['quantity']?.toString(),
      organic: map['organic']?.toString(),
      expirydate: map['expirydate']?.toString(),
      storageinstruction: map['storageinstruction']?.toString(),
      dietarypreference: map['dietarypreference']?.toString(),

      // LAPTOP
      graphics: map['graphics']?.toString(),
      screensize: map['screensize']?.toString(),
      operatingsystem: map['operatingsystem']?.toString(),
      port: map['port']?.toString(),

      // FOOTWEAR
      footwearmaterial: map['footwearmaterial']?.toString(),
      footweartype: map['footweartype']?.toString(),
      shoesize: map['shoesize']?.toString(),
      heelheight: map['heelheight']?.toString(),
      solematerial: map['solematerial']?.toString(),
      toeshape: map['toeshape']?.toString(),
      // Smart rating detection: checks multiple common field names
      rating: _parseNum(
        map['rating'] ?? 
        map['avg_rating'] ?? 
        map['average_rating'] ?? 
        map['product_rating'] ?? 
        map['overall_rating']
      ).toDouble(),
      discount: _parseInt(map['discount']),
      pickup_location: map['pickup_location']?.toString(),
    );
  }

  // 🔥 ROBUST PARSERS for Excel uploads
  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    return int.tryParse(value.toString()) ?? 0;
  }

  static num _parseNum(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value;
    return num.tryParse(value.toString()) ?? 0.0;
  }

  static List<String>? _parseStringList(dynamic value) {
    if (value == null || value is! List) return null;
    try {
      return value.map((e) => e?.toString() ?? '').where((s) => s.isNotEmpty).toList();
    } catch (e) {
      return null;
    }
  }

  String toJson() => json.encode(toMap());

  factory ProductModel.fromJson(String source) =>
      ProductModel.fromMap(json.decode(source) as Map<String, dynamic>);

  // YOUR EXISTING METHODS - UNCHANGED
  Map<String, dynamic> getDetailsByCategory() {
    final allDetails = {
      'brand': brand,
      'material': material,
      'fit': fit,
      'pattern': pattern,
      'sleevetype': sleevetype,
      'careinstruction': careinstruction,
      'sizeoptions': sizeoptions,
      'hsncode': hsncode,
      'weight': weight,
      'length': length,
      'width': width,
      'height': height,
      'fittype': fittype,
      'gender': gender,
      'necktype': necktype,
      'occasion': occasion,
      'stitchtype': stitchtype,
      'vendor': vendor,
      'variantsku': variantsku,
      'closuretype': closuretype,
      'embroiderystyle': embroiderystyle,
      'lining': lining,
      'model': model,
      'neckstyle': neckstyle,
      'padtype': padtype,
      'pockets': pockets,
      'printtype': printtype,
      'productlength': productlength,
      'producttype': producttype,
      'risestyle': risestyle,
      'sidetype': sidetype,
      'sleeve': sleeve,
      'sleevestyle': sleevestyle,
      'slittype': slittype,
      'specialfeatures': specialfeatures,
      'straptype': straptype,
      'style': style,
      'transparent': transparent,
      'type': type,
      'worktype': worktype,
      'blouseavailability': blouseavailability,
      'patterncoverage': patterncoverage,
      'age': age,
      'agegroup': agegroup,
      'waiststyle': waiststyle,
      'mobilecolor': mobilecolor,
      'ram': ram,
      'storage': storage,
      'battery': battery,
      'camera': camera,
      'processor': processor,
      'display': display,
      'os': os,
      'connectivity': connectivity,
      'warranty': warranty,
      'color': color,
      'designoptions': designoptions,
      'resolution': resolution,
      'displaytype': displaytype,
      'smartfeatures': smartfeatures,
      'energyrating': energyrating,
      'powerconsumption': powerconsumption,
      'expdate': expdate,
      'mfgdate': mfgdate,
      'highlight': highlight,
      'otherhighlights': otherhighlights,
      'jewellerymaterial': jewellerymaterial,
      'purity': purity,
      'jewelleryweight': jewelleryweight,
      'jewellerycolor': jewellerycolor,
      'jewellerysize': jewellerysize,
      'gemstone': gemstone,
      'certification': certification,
      'title': title,
      'author': author,
      'publisher': publisher,
      'edition': edition,
      'language': language,
      'isbn': isbn,
      'binding': binding,
      'genre': genre,
      'framematerial': framematerial,
      'mountingtype': mountingtype,
      'shadecolor': shadecolor,
      'beautytype': beautytype,
      'ingredients': ingredients,
      'skinhairtype': skinhairtype,
      'beautyweightvolume': beautyweightvolume,
      'beautyexpirydate': beautyexpirydate,
      'dermatologicallytested': dermatologicallytested,
      'dimension': dimension,
      'weightcapacity': weightcapacity,
      'assembly': assembly,
      'roomtype': roomtype,
      'weightvolume': weightvolume,
      'quantity': quantity,
      'organic': organic,
      'expirydate': expirydate,
      'storageinstruction': storageinstruction,
      'dietarypreference': dietarypreference,
      'graphics': graphics,
      'screensize': screensize,
      'operatingsystem': operatingsystem,
      'port': port,
      'footwearmaterial': footwearmaterial,
      'footweartype': footweartype,
      'shoesize': shoesize,
      'heelheight': heelheight,
      'solematerial': solematerial,
      'toeshape': toeshape,
      'rating': rating,
      'discount': discount,
      'pickup_location': pickup_location,
    };

    final details = AvoidNullValues.removeNullValuesDeep(allDetails);
    return details;
  }

  @override
  String toString() {
    return 'ProductModel(productid: $productid, name: $name, description: $description, category: $category, subcategory: $subcategory, basesku: $basesku, brand: $brand, price: $price, offerprice: $offerprice, stock: $stock, images: $images, sellerid: $sellerid, sellerID: $sellerID, sellerId: $sellerId, pickup_location: $pickup_location, sizevariants: $sizevariants, timestamp: $timestamp, date: $date, material: $material, fit: $fit, pattern: $pattern, sleevetype: $sleevetype, careinstruction: $careinstruction, sizeoptions: $sizeoptions, hsncode: $hsncode, weight: $weight, length: $length, width: $width, height: $height, fittype: $fittype, gender: $gender, necktype: $necktype, occasion: $occasion, stitchtype: $stitchtype, vendor: $vendor, variantsku: $variantsku, closuretype: $closuretype, embroiderystyle: $embroiderystyle, lining: $lining, model: $model, neckstyle: $neckstyle, padtype: $padtype, pockets: $pockets, printtype: $printtype, productlength: $productlength, producttype: $producttype, risestyle: $risestyle, sidetype: $sidetype, sleeve: $sleeve, sleevestyle: $sleevestyle, slittype: $slittype, specialfeatures: $specialfeatures, straptype: $straptype, style: $style, transparent: $transparent, type: $type, worktype: $worktype, blouseavailability: $blouseavailability, patterncoverage: $patterncoverage, age: $age, agegroup: $agegroup, waiststyle: $waiststyle, mobilecolor: $mobilecolor, ram: $ram, storage: $storage, battery: $battery, camera: $camera, processor: $processor, display: $display, os: $os, connectivity: $connectivity, warranty: $warranty, color: $color, designoptions: $designoptions, resolution: $resolution, displaytype: $displaytype, smartfeatures: $smartfeatures, energyrating: $energyrating, powerconsumption: $powerconsumption, expdate: $expdate, mfgdate: $mfgdate, highlight: $highlight, otherhighlights: $otherhighlights, jewellerymaterial: $jewellerymaterial, purity: $purity, jewelleryweight: $jewelleryweight, jewellerycolor: $jewellerycolor, jewellerysize: $jewellerysize, gemstone: $gemstone, certification: $certification, title: $title, author: $author, publisher: $publisher, edition: $edition, language: $language, isbn: $isbn, binding: $binding, genre: $genre, framematerial: $framematerial, mountingtype: $mountingtype, shadecolor: $shadecolor, beautytype: $beautytype, ingredients: $ingredients, skinhairtype: $skinhairtype, beautyweightvolume: $beautyweightvolume, beautyexpirydate: $beautyexpirydate, dermatologicallytested: $dermatologicallytested, dimension: $dimension, weightcapacity: $weightcapacity, assembly: $assembly, roomtype: $roomtype, weightvolume: $weightvolume, quantity: $quantity, organic: $organic, expirydate: $expirydate, storageinstruction: $storageinstruction, dietarypreference: $dietarypreference, graphics: $graphics, screensize: $screensize, operatingsystem: $operatingsystem, port: $port, footwearmaterial: $footwearmaterial, footweartype: $footweartype, shoesize: $shoesize, heelheight: $heelheight, solematerial: $solematerial, toeshape: $toeshape)';
  }
}
