// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'harvest_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class HarvestExpenseModelAdapter extends TypeAdapter<HarvestExpenseModel> {
  @override
  final int typeId = 10;

  @override
  HarvestExpenseModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HarvestExpenseModel(
      id: fields[0] as String,
      label: fields[1] as String,
      amount: fields[2] as double,
      category: fields[3] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, HarvestExpenseModel obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.label)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.category);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HarvestExpenseModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class HarvestModelAdapter extends TypeAdapter<HarvestModel> {
  @override
  final int typeId = 2;

  @override
  HarvestModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HarvestModel(
      id: fields[0] as String,
      cropType: fields[1] as String,
      harvestDate: fields[2] as DateTime,
      quantity: fields[3] as double,
      unit: fields[4] as String,
      pricePerUnit: fields[5] as double,
      income: fields[6] as double,
      expenses: (fields[7] as List).cast<HarvestExpenseModel>(),
      notes: fields[8] as String?,
      plotName: fields[9] as String?,
      cropName: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, HarvestModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.cropType)
      ..writeByte(2)
      ..write(obj.harvestDate)
      ..writeByte(3)
      ..write(obj.quantity)
      ..writeByte(4)
      ..write(obj.unit)
      ..writeByte(5)
      ..write(obj.pricePerUnit)
      ..writeByte(6)
      ..write(obj.income)
      ..writeByte(7)
      ..write(obj.expenses)
      ..writeByte(8)
      ..write(obj.notes)
      ..writeByte(9)
      ..write(obj.plotName)
      ..writeByte(10)
      ..write(obj.cropName);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HarvestModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
