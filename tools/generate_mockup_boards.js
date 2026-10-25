const modules = [
  './boards_mobile_auth',
  './boards_mobile_patient',
  './boards_mobile_doctor_reception',
  './boards_mobile_nurse_manager',
  './boards_mobile_admin_system',
  './boards_desktop_clinical',
  './boards_desktop_ops',
];

for (const mod of modules) {
  const board = require(mod);
  board.run();
}

console.log('Mockup generation complete:', require('./mockup_lib').OUT);
