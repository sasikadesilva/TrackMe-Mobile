// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bill_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class BillItemModelAdapter extends TypeAdapter<BillItemModel> {
  @override
  final int typeId = 9;

  @override
  BillItemModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BillItemModel(
      name: fields[0] as String,
      quantity: fields[1] as double,
      unitPrice: fields[2] as double,
      total: fields[3] as double,
      unit: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, BillItemModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.quantity)
      ..writeByte(2)
      ..write(obj.unitPrice)
      ..writeByte(3)
      ..write(obj.total)
      ..writeByte(4)
      ..write(obj.unit);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BillItemModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class BillModelAdapter extends TypeAdapter<BillModel> {
  @override
  final int typeId = 3;

  @override
  BillModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BillModel(
      id: fields[0] as String,
      billNumber: fields[1] as String,
      customerName: fields[2] as String,
      customerPhone: fields[3] as String?,
      items: (fields[4] as List).cast<BillItemModel>(),
      subtotal: fields[5] as double,
      total: fields[6] as double,
      status: fields[7] as String,
      billDate: fields[8] as DateTime,
      shareId: fields[9] as String,
      notes: fields[10] as String?,
      discountValue: fields[11] as double,
      taxRate: fields[12] as double,
      isShared: fields[13] == null ? false : fields[13] as bool,
      sharedByName: fields[14] as String?,
      includedInAnalytics: fields[15] == null ? true : fields[15] as bool,
      customerAddress: fields[16] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, BillModel obj) {
    writer
      ..writeByte(17)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.billNumber)
      ..writeByte(2)
      ..write(obj.customerName)
      ..writeByte(3)
      ..write(obj.customerPhone)
      ..writeByte(4)
      ..write(obj.items)
      ..writeByte(5)
      ..write(obj.subtotal)
      ..writeByte(6)
      ..write(obj.total)
      ..writeByte(7)
      ..write(obj.status)
      ..writeByte(8)
      ..write(obj.billDate)
      ..writeByte(9)
      ..write(obj.shareId)
      ..writeByte(10)
      ..write(obj.notes)
      ..writeByte(11)
      ..write(obj.discountValue)
      ..writeByte(12)
      ..write(obj.taxRate)
      ..writeByte(13)
      ..write(obj.isShared)
      ..writeByte(14)
      ..write(obj.sharedByName)
      ..writeByte(15)
      ..write(obj.includedInAnalytics)
      ..writeByte(16)
      ..write(obj.customerAddress);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BillModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
