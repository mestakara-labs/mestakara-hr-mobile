import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';

AppUser _user({String nik = '', String reg = ''}) => AppUser(
  id: '1',
  name: 'A. SUKMANA',
  username: 'uji',
  email: '',
  nik: nik,
  registrationNumber: reg,
  positionName: '',
  subUnitName: '',
  employmentStatus: 'Karyawan Casual',
  workGroupName: '',
  supervisorName: '',
  capabilities: const Capabilities(
    canClockSelf: true,
    canClockForSubordinates: false,
    canApprove: false,
    canSelfService: true,
  ),
);

void main() {
  test('idLabel: NIK bila ada, No. Reg bila NIK kosong', () {
    expect(_user(nik: '123', reg: '7530').idLabel, 'NIK 123');
    expect(_user(reg: '7530').idLabel, 'No. Reg 7530');
    expect(_user().idLabel, '-');
  });
}
