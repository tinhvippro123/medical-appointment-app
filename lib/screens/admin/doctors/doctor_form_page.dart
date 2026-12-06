import 'package:flutter/material.dart';
import '../../../core/widgets/upload_image_picker.dart';
import '../../../core/network/api_exception.dart';
import '../../../models/department.dart';
import '../../../models/doctor.dart';
import '../../../models/room.dart';
import '../../../repositories/department_repository.dart';
import '../../../repositories/doctor_repository.dart';
import '../../../repositories/room_repository.dart';

class DoctorFormPage extends StatefulWidget {
  const DoctorFormPage({
    super.key,
    this.doctor,
    this.doctorRepository,
    this.departmentRepository,
    this.roomRepository,
  });

  final Doctor? doctor;
  final DoctorRepository? doctorRepository;
  final DepartmentRepository? departmentRepository;
  final RoomRepository? roomRepository;

  bool get isEdit => doctor != null;

  @override
  State<DoctorFormPage> createState() => _DoctorFormPageState();
}

class _DoctorFormPageState extends State<DoctorFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final DoctorRepository _doctorRepository =
      widget.doctorRepository ?? DoctorRepository();
  late final DepartmentRepository _departmentRepository =
      widget.departmentRepository ?? DepartmentRepository();
  late final RoomRepository _roomRepository =
      widget.roomRepository ?? RoomRepository();

  late final TextEditingController _fullNameController;
  late final TextEditingController _qualificationController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _experienceYearsController;
  late final TextEditingController _descriptionController;

  int? _selectedDepartmentId;
  int? _selectedRoomId;
  UploadImage? _selectedImage;

  List<Department> _departments = [];
  List<Room> _rooms = [];

  bool _isLoadingDepartments = true;
  bool _isLoadingRooms = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final d = widget.doctor;
    _fullNameController = TextEditingController(text: d?.fullName ?? '');
    _qualificationController =
        TextEditingController(text: d?.qualification ?? '');
    _emailController = TextEditingController(text: d?.email ?? '');
    _phoneController = TextEditingController(text: d?.phone ?? '');
    _experienceYearsController = TextEditingController(
      text: d != null ? d.experienceYears.toString() : '0',
    );
    _descriptionController = TextEditingController(text: d?.description ?? '');

    _selectedDepartmentId = d?.departmentId;

    _initData();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _qualificationController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _experienceYearsController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    await _loadDepartments();

    if (widget.isEdit && _selectedDepartmentId != null) {
      await _loadRoomsForDepartment(
        _selectedDepartmentId!,
        targetRoomId: widget.doctor?.roomId,
      );
    }
  }

  Future<void> _loadDepartments() async {
    setState(() => _isLoadingDepartments = true);
    try {
      final list = await _departmentRepository.list();
      if (mounted) {
        setState(() {
          _departments = list;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể tải danh sách chuyên khoa.'),
            backgroundColor: Color(0xffef4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingDepartments = false);
    }
  }

  Future<void> _loadRoomsForDepartment(
    int departmentId, {
    int? targetRoomId,
  }) async {
    setState(() {
      _isLoadingRooms = true;
      _selectedRoomId = null;
    });

    try {
      final allRooms = await _roomRepository.getRooms(
        departmentId: departmentId,
      );

      final activeRooms = allRooms.where((r) => r.isActive).toList();

      if (targetRoomId != null) {
        final alreadyInActive = activeRooms.any((r) => r.id == targetRoomId);
        if (!alreadyInActive) {
          final existing = allRooms.where((r) => r.id == targetRoomId).firstOrNull;
          final fallbackRoom = existing ??
              Room(
                id: targetRoomId,
                roomNumber: widget.doctor?.roomNumber ?? '?',
                floor: widget.doctor?.floor ?? 0,
                departmentId: departmentId,
                isActive: false,
              );
          activeRooms.insert(0, fallbackRoom);
        }
      }

      if (mounted) {
        setState(() {
          _rooms = activeRooms;
          if (targetRoomId != null &&
              activeRooms.any((r) => r.id == targetRoomId)) {
            _selectedRoomId = targetRoomId;
          } else {
            _selectedRoomId = null;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _rooms = []);
      }
    } finally {
      if (mounted) setState(() => _isLoadingRooms = false);
    }
  }

  void _onDepartmentChanged(int? newDepartmentId) {
    if (newDepartmentId == _selectedDepartmentId) return;

    setState(() {
      _selectedDepartmentId = newDepartmentId;
      _selectedRoomId = null;
      _rooms = [];
    });

    if (newDepartmentId != null) {
      _loadRoomsForDepartment(newDepartmentId);
    }
  }

  String? get _selectedDepartmentFeeText {
    final deptId = _selectedDepartmentId;
    if (deptId == null) return null;
    for (final dept in _departments) {
      if (dept.id == deptId && dept.consultationFee != null) {
        final s = dept.consultationFee!.round().toString();
        final buffer = StringBuffer();
        for (var i = 0; i < s.length; i++) {
          if (i > 0 && (s.length - i) % 3 == 0) {
            buffer.write('.');
          }
          buffer.write(s[i]);
        }
        return '${buffer.toString()} đ';
      }
    }
    final existing = widget.doctor;
    if (existing != null &&
        existing.departmentId == deptId &&
        existing.consultationFee > 0) {
      return existing.feeFormatted;
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final exp = int.parse(_experienceYearsController.text.trim());

      final input = DoctorFormInput(
        fullName: _fullNameController.text.trim(),
        qualification: _qualificationController.text.trim().isEmpty
            ? null
            : _qualificationController.text.trim(),
        email: _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        departmentId: _selectedDepartmentId!,
        roomId: _selectedRoomId,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        experienceYears: exp,
      );

      if (widget.isEdit) {
        await _doctorRepository.updateDoctor(
          widget.doctor!.id,
          input,
          imageBytes: _selectedImage?.bytes,
          imageFilename: _selectedImage?.filename,
          avatarUrl: _selectedImage?.url,
        );
      } else {
        await _doctorRepository.createDoctor(
          input,
          imageBytes: _selectedImage?.bytes,
          imageFilename: _selectedImage?.filename,
          avatarUrl: _selectedImage?.url,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEdit
                ? 'Cập nhật bác sĩ thành công.'
                : 'Thêm bác sĩ mới thành công.',
          ),
          backgroundColor: const Color(0xff10b981),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException
          ? e.displayMessage
          : 'Không thể lưu thông tin bác sĩ. Vui lòng thử lại.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: const Color(0xffef4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEdit ? 'Sửa thông tin Bác sĩ' : 'Thêm Bác sĩ mới',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              UploadImagePicker(
                currentImageUrl: _doctorRepository.imageUrl(widget.doctor?.avatarUrl),
                selection: _selectedImage,
                enabled: !_isSubmitting,
                maxMegabytes: 2,
                allowWebp: true,
                onChanged: (selection) => setState(() => _selectedImage = selection),
              ),
              const SizedBox(height: 24),

              TextFormField(
                key: const ValueKey('doctor-name-field'),
                controller: _fullNameController,
                maxLength: 60,
                decoration: InputDecoration(
                  labelText: 'Họ và tên bác sĩ *',
                  hintText: 'Nhập họ và tên đầy đủ',
                  counterText: '',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (val) {
                  final trimmed = val?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Vui lòng nhập họ và tên bác sĩ';
                  }
                  if (trimmed.length < 2 || trimmed.length > 60) {
                    return 'Họ và tên phải từ 2 đến 60 ký tự';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                key: const ValueKey('doctor-qualification-field'),
                controller: _qualificationController,
                maxLength: 50,
                decoration: InputDecoration(
                  labelText: 'Bằng cấp / Học vị',
                  hintText: 'Ví dụ: ThS.BS, BS.CKI, PGS.TS.BS...',
                  counterText: '',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.school_outlined),
                ),
                validator: (val) {
                  if (val != null && val.trim().length > 50) {
                    return 'Bằng cấp không được vượt quá 50 ký tự';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('doctor-email-field'),
                      controller: _emailController,
                      maxLength: 100,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        hintText: 'bacsi@example.com',
                        counterText: '',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                      validator: (val) {
                        if (val != null && val.trim().isNotEmpty) {
                          final emailRegExp = RegExp(
                            r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                          );
                          if (!emailRegExp.hasMatch(val.trim())) {
                            return 'Email không đúng định dạng';
                          }
                          if (val.trim().length > 100) {
                            return 'Email tối đa 100 ký tự';
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('doctor-phone-field'),
                      controller: _phoneController,
                      maxLength: 10,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Số điện thoại',
                        hintText: '09xxxxxxxx',
                        counterText: '',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.phone_outlined),
                      ),
                      validator: (val) {
                        if (val != null && val.trim().isNotEmpty) {
                          final phoneRegExp = RegExp(r'^0[35789]\d{8}$');
                          if (!phoneRegExp.hasMatch(val.trim())) {
                            return 'SĐT 10 số (03, 05, 07, 08, 09)';
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<int>(
                key: const ValueKey('doctor-department-dropdown'),
                initialValue: _selectedDepartmentId,
                decoration: InputDecoration(
                  labelText: 'Chuyên khoa *',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.local_hospital_outlined),
                ),
                hint: _isLoadingDepartments
                    ? const Text('Đang tải danh sách khoa...')
                    : const Text('Chọn chuyên khoa'),
                items: _departments.map((dept) {
                  return DropdownMenuItem<int>(
                    value: dept.id,
                    child: Text(dept.name),
                  );
                }).toList(),
                onChanged: _onDepartmentChanged,
                validator: (val) {
                  if (val == null) {
                    return 'Vui lòng chọn chuyên khoa';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<int>(
                key: const ValueKey('doctor-room-dropdown'),
                initialValue: _selectedRoomId,
                decoration: InputDecoration(
                  labelText: 'Phòng khám',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.meeting_room_outlined),
                  suffixIcon: _isLoadingRooms
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                ),
                hint: _selectedDepartmentId == null
                    ? const Text('Vui lòng chọn chuyên khoa trước')
                    : _isLoadingRooms
                        ? const Text('Đang tải danh sách phòng...')
                        : _rooms.isEmpty
                            ? const Text('Khoa này chưa có phòng khám nào')
                            : const Text('Chọn phòng khám (tùy chọn)'),
                items: _rooms.map((room) {
                  final inactiveTag = !room.isActive ? ' - (Không hoạt động)' : '';
                  return DropdownMenuItem<int>(
                    value: room.id,
                    child: Text('${room.displayLabel}$inactiveTag'),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedRoomId = val),
              ),
              const SizedBox(height: 16),

              TextFormField(
                key: const ValueKey('doctor-experience-field'),
                controller: _experienceYearsController,
                maxLength: 2,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Năm kinh nghiệm *',
                  hintText: '0 - 60',
                  counterText: '',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.work_history_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nhập năm kinh nghiệm';
                  }
                  final num = int.tryParse(val.trim());
                  if (num == null || num < 0 || num > 60) {
                    return 'Từ 0 đến 60 năm';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Container(
                key: const ValueKey('doctor-department-fee-info'),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xffeaf5ff),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xffbfdbfe)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.payments_outlined,
                      size: 20,
                      color: Color(0xff1677e8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _selectedDepartmentFeeText != null
                            ? 'Phí khám theo chuyên khoa: $_selectedDepartmentFeeText'
                            : 'Phí khám tự động áp dụng theo chuyên khoa đã chọn.',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xff103f87),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                key: const ValueKey('doctor-description-field'),
                controller: _descriptionController,
                maxLength: 2000,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Mô tả quá trình công tác / tiểu sử',
                  hintText: 'Nhập thông tin giới thiệu về bác sĩ...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) {
                  if (val != null && val.trim().length > 2000) {
                    return 'Mô tả không được vượt quá 2000 ký tự';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),

              FilledButton(
                key: const ValueKey('submit-doctor-button'),
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.isEdit ? 'Lưu thay đổi' : 'Tạo bác sĩ mới',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
