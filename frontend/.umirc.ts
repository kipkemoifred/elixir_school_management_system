import { defineConfig } from '@umijs/max';

export default defineConfig({
  antd: {},
  // English UI strings for antd and Pro Components (Umi defaults to zh-CN).
  locale: { default: 'en-US', antd: true, baseNavigator: false },
  access: {},
  model: {},
  initialState: {},
  layout: {
    title: 'School MS',
  },
  routes: [
    { path: '/login', component: './Login', layout: false },
    { path: '/parent/login', component: './ParentLogin', layout: false },
    { path: '/print/report-card/:id', component: './Print/ReportCard', layout: false },
    { path: '/print/statement/:id', component: './Print/Statement', layout: false },
    { path: '/', component: './Index', hideInMenu: true },

    { name: 'Dashboard', path: '/dashboard', icon: 'DashboardOutlined', component: './Dashboard', access: 'isStaff' },
    { name: 'Schools', path: '/platform/schools', icon: 'BankOutlined', component: './Platform/Schools', access: 'canPlatform' },

    { name: 'Students', path: '/students', icon: 'TeamOutlined', component: './Students', access: 'canStudents' },
    { path: '/students/import', component: './Students/Import', access: 'canManageStudents' },
    { path: '/students/:id', component: './Students/Detail', access: 'canStudents' },

    {
      name: 'Finance',
      path: '/finance',
      icon: 'WalletOutlined',
      access: 'canFinance',
      routes: [
        { name: 'Payments', path: '/finance/payments', component: './Finance/Payments' },
        { name: 'Fee arrears', path: '/finance/arrears', component: './Finance/Arrears' },
        { name: 'M-Pesa', path: '/finance/mpesa', component: './Finance/Mpesa', access: 'canMpesa' },
        { name: 'Fee structure', path: '/finance/fee-structure', component: './Finance/FeeStructure' },
      ],
    },

    { name: 'Exams & results', path: '/exams', icon: 'FileDoneOutlined', component: './Exams', access: 'canExams' },
    { path: '/exams/:id', component: './Exams/Detail', access: 'canExams' },

    { name: 'SMS log', path: '/sms', icon: 'MessageOutlined', component: './Sms', access: 'canSms' },

    {
      name: 'Setup',
      path: '/setup',
      icon: 'SettingOutlined',
      access: 'canSetup',
      routes: [
        { name: 'Years & terms', path: '/setup/years', component: './Setup/Years' },
        { name: 'Classes & subjects', path: '/setup/classes', component: './Setup/Classes' },
        { name: 'Staff', path: '/setup/staff', component: './Setup/Staff' },
        { name: 'School settings', path: '/setup/settings', component: './Setup/Settings' },
      ],
    },

    { name: 'My children', path: '/portal', icon: 'HomeOutlined', component: './Portal', access: 'canPortal' },
    { path: '/portal/child/:id', component: './Portal/Child', access: 'canPortal' },
  ],
  // Phoenix runs on :4000; proxying keeps the browser on one origin, so no CORS in dev.
  proxy: {
    '/api': { target: 'http://localhost:4000', changeOrigin: true },
  },
  npmClient: 'npm',
});
