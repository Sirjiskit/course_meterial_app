// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'course_material.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CourseMaterialAdapter extends TypeAdapter<CourseMaterial> {
  @override
  final int typeId = 0;

  @override
  CourseMaterial read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CourseMaterial(
      id: fields[0] as String,
      courseId: fields[1] as String,
      title: fields[2] as String,
      fileBase64: fields[3] as String,
      fileName: fields[4] as String,
      fileExtension: fields[5] as String,
      fileSizeKB: fields[6] as String,
      uploadedAt: fields[7] as DateTime,
      localPath: fields[8] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, CourseMaterial obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.courseId)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.fileBase64)
      ..writeByte(4)
      ..write(obj.fileName)
      ..writeByte(5)
      ..write(obj.fileExtension)
      ..writeByte(6)
      ..write(obj.fileSizeKB)
      ..writeByte(7)
      ..write(obj.uploadedAt)
      ..writeByte(8)
      ..write(obj.localPath);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseMaterialAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
