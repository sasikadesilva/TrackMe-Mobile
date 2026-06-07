// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vehicle_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class VehicleDocumentModelAdapter extends TypeAdapter<VehicleDocumentModel> {
  @override
  final int typeId = 7;

  @override
  VehicleDocumentModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return VehicleDocumentModel(
      id: fields[0] as String,
      type: fields[1] as String,
      name: fields[2] as String,
      fileUrl: fields[3] as String?,
      expiryDate: fields[4] as DateTime?,
      issueDate: fields[5] as DateTime?,
      notes: fields[6] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, VehicleDocumentModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.type)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.fileUrl)
      ..writeByte(4)
      ..write(obj.expiryDate)
      ..writeByte(5)
      ..write(obj.issueDate)
      ..writeByte(6)
      ..write(obj.notes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VehicleDocumentModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ServiceRecordModelAdapter extends TypeAdapter<ServiceRecordModel> {
  @override
  final int typeId = 8;

  @override
  ServiceRecordModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ServiceRecordModel(
      id: fields[0] as String,
      date: fields[1] as DateTime,
      description: fields[2] as String,
      cost: fields[3] as double,
      serviceType: fields[4] as String?,
      mileage: fields[5] as int?,
      serviceCenter: fields[6] as String?,
      notes: fields[7] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, ServiceRecordModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.cost)
      ..writeByte(4)
      ..write(obj.serviceType)
      ..writeByte(5)
      ..write(obj.mileage)
      ..writeByte(6)
      ..write(obj.serviceCenter)
      ..writeByte(7)
      ..write(obj.notes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ServiceRecordModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class VehicleModelAdapter extends TypeAdapter<VehicleModel> {
  @override
  final int typeId = 1;

  @override
  VehicleModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return VehicleModel(
      id: fields[0] as String,
      make: fields[1] as String,
      model: fields[2] as String,
      year: fields[3] as int,
      plateNumber: fields[4] as String,
      color: fields[5] as String?,
      fuelType: fields[6] as String?,
      vehicleType: fields[7] as String?,
      currentMileage: fields[8] as int,
      photo: fields[9] as String?,
      documents: (fields[10] as List).cast<VehicleDocumentModel>(),
      services: (fields[11] as List).cast<ServiceRecordModel>(),
      notes: fields[12] as String?,
      syncPending: fields[13] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, VehicleModel obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.make)
      ..writeByte(2)
      ..write(obj.model)
      ..writeByte(3)
      ..write(obj.year)
      ..writeByte(4)
      ..write(obj.plateNumber)
      ..writeByte(5)
      ..write(obj.color)
      ..writeByte(6)
      ..write(obj.fuelType)
      ..writeByte(7)
      ..write(obj.vehicleType)
      ..writeByte(8)
      ..write(obj.currentMileage)
      ..writeByte(9)
      ..write(obj.photo)
      ..writeByte(10)
      ..write(obj.documents)
      ..writeByte(11)
      ..write(obj.services)
      ..writeByte(12)
      ..write(obj.notes)
      ..writeByte(13)
      ..write(obj.syncPending);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VehicleModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
