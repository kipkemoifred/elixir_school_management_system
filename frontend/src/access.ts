import type { InitialState } from './app';

// Mirrors SchoolMs.Policy on the backend via `me.permissions`.
export default (state: InitialState | undefined) => {
  const p = new Set(state?.me?.permissions ?? []);
  const has = (name: string) => p.has(name);

  return {
    isLoggedIn: !!state?.me,
    isStaff: has('students_read') || has('exams_read') || has('finance_read'),
    canPlatform: has('platform_manage'),
    canSetup: has('setup_manage'),
    canStaff: has('staff_manage'),
    canSettings: has('settings_manage'),
    canStudents: has('students_read'),
    canManageStudents: has('students_manage'),
    canFinance: has('finance_read'),
    canManageFinance: has('finance_manage'),
    canMpesa: has('mpesa_manage'),
    canSms: has('sms_read'),
    canSendSms: has('sms_send'),
    canExams: has('exams_read'),
    canManageExams: has('exams_manage'),
    canMarks: has('marks_enter'),
    canResults: has('results_read'),
    canPortal: has('portal_read'),
  };
};
