/* eslint-disable */
import * as types from './graphql';
import { TypedDocumentNode as DocumentNode } from '@graphql-typed-document-node/core';

/**
 * Map of all GraphQL operations in the project.
 *
 * This map has several performance disadvantages:
 * 1. It is not tree-shakeable, so it will include all operations in the project.
 * 2. It is not minifiable, so the string of a GraphQL query will be multiple times inside the bundle.
 * 3. It does not support dead code elimination, so it will add unused operations.
 *
 * Therefore it is highly recommended to use the babel or swc plugin for production.
 * Learn more about it here: https://the-guild.dev/graphql/codegen/plugins/presets/preset-client#reducing-bundle-size
 */
type Documents = {
    "\n  mutation Logout($refreshToken: String!) {\n    logout(refreshToken: $refreshToken)\n  }\n": typeof types.LogoutDocument,
    "\n  mutation SwitchSchool($membershipId: ID!) {\n    switchSchool(membershipId: $membershipId) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n": typeof types.SwitchSchoolDocument,
    "\n  mutation RecordPayment($input: PaymentInput!) {\n    recordPayment(input: $input) {\n      id\n      reference\n      amountCents\n    }\n  }\n": typeof types.RecordPaymentDocument,
    "\n  mutation AddAdjustment($input: AdjustmentInput!) {\n    addAdjustment(input: $input)\n  }\n": typeof types.AddAdjustmentDocument,
    "\n  query FinanceSummary {\n    collections {\n      method\n      totalCents\n      count\n    }\n    arrears {\n      balanceCents\n    }\n    mpesaTransactions(status: \"unmatched\") {\n      id\n    }\n    currentTerm {\n      label\n    }\n  }\n": typeof types.FinanceSummaryDocument,
    "\n  query MyClasses {\n    teachingAssignments(mine: true) {\n      id\n      stream {\n        id\n        name\n      }\n      subject {\n        id\n        name\n      }\n    }\n    exams {\n      id\n      name\n      status\n      term {\n        label\n      }\n    }\n  }\n": typeof types.MyClassesDocument,
    "\n  query ExamDetail($id: ID!) {\n    exam(id: $id) {\n      id\n      name\n      status\n      term {\n        label\n        academicYear {\n          id\n        }\n      }\n    }\n    subjects {\n      id\n      code\n      name\n    }\n  }\n": typeof types.ExamDetailDocument,
    "\n  query ExamStreams($yearId: ID) {\n    streams(academicYearId: $yearId) {\n      id\n      name\n      classTeacher {\n        id\n      }\n    }\n  }\n": typeof types.ExamStreamsDocument,
    "\n  query MyAssignments {\n    teachingAssignments(mine: true) {\n      stream {\n        id\n      }\n      subject {\n        id\n      }\n    }\n  }\n": typeof types.MyAssignmentsDocument,
    "\n  query MarksSheet($examId: ID!, $streamId: ID!, $subjectId: ID!) {\n    marksSheet(examId: $examId, streamId: $streamId, subjectId: $subjectId) {\n      locked\n      rows {\n        score\n        student {\n          id\n          admissionNo\n          fullName\n        }\n      }\n    }\n  }\n": typeof types.MarksSheetDocument,
    "\n  mutation EnterMarks($input: EnterMarksInput!) {\n    enterMarks(input: $input) {\n      locked\n    }\n  }\n": typeof types.EnterMarksDocument,
    "\n  query StreamResults($examId: ID!, $streamId: ID!) {\n    streamResults(examId: $examId, streamId: $streamId) {\n      total\n      mean\n      meanGrade\n      position\n      outOf\n      student {\n        id\n        admissionNo\n        fullName\n      }\n      subjects {\n        subjectId\n        code\n        score\n        grade\n      }\n    }\n  }\n": typeof types.StreamResultsDocument,
    "\n  query ReportCards($examId: ID!, $streamId: ID) {\n    reportCards(examId: $examId, streamId: $streamId) {\n      id\n      mean\n      meanGrade\n      position\n      outOf\n      classTeacherRemark\n      headTeacherRemark\n      student {\n        id\n        admissionNo\n        fullName\n      }\n    }\n  }\n": typeof types.ReportCardsDocument,
    "\n  mutation GenerateReportCards($examId: ID!) {\n    generateReportCards(examId: $examId)\n  }\n": typeof types.GenerateReportCardsDocument,
    "\n  mutation PublishExam($examId: ID!) {\n    publishExam(examId: $examId) {\n      id\n      status\n    }\n  }\n": typeof types.PublishExamDocument,
    "\n  mutation UpdateRemarks($id: ID!, $input: RemarksInput!) {\n    updateRemarks(id: $id, input: $input) {\n      id\n      classTeacherRemark\n      headTeacherRemark\n    }\n  }\n": typeof types.UpdateRemarksDocument,
    "\n  query Exams {\n    exams {\n      id\n      name\n      status\n      publishedAt\n      term {\n        id\n        label\n      }\n    }\n  }\n": typeof types.ExamsDocument,
    "\n  mutation CreateExam($input: ExamInput!) {\n    createExam(input: $input) {\n      id\n    }\n  }\n": typeof types.CreateExamDocument,
    "\n  query Arrears($streamId: ID, $minBalanceCents: Cents) {\n    arrears(streamId: $streamId, minBalanceCents: $minBalanceCents) {\n      balanceCents\n      student {\n        id\n        admissionNo\n        fullName\n      }\n      stream {\n        name\n      }\n      contact {\n        name\n        phone\n      }\n    }\n  }\n": typeof types.ArrearsDocument,
    "\n  mutation SendReminders($streamId: ID, $minBalanceCents: Cents) {\n    sendFeeReminders(streamId: $streamId, minBalanceCents: $minBalanceCents)\n  }\n": typeof types.SendRemindersDocument,
    "\n  query FeeStructure($termId: ID!) {\n    feeItems {\n      id\n      name\n    }\n    gradeLevels {\n      id\n      name\n    }\n    feeStructure(termId: $termId) {\n      id\n      amountCents\n      gradeLevel {\n        id\n      }\n      feeItem {\n        id\n      }\n    }\n  }\n": typeof types.FeeStructureDocument,
    "\n  mutation SetFeeLine($input: FeeLineInput!) {\n    setFeeLine(input: $input) {\n      id\n    }\n  }\n": typeof types.SetFeeLineDocument,
    "\n  mutation CreateFeeItem($name: String!) {\n    createFeeItem(name: $name) {\n      id\n    }\n  }\n": typeof types.CreateFeeItemDocument,
    "\n  mutation GenerateInvoices($termId: ID!) {\n    generateInvoices(termId: $termId) {\n      created\n      skipped\n      totalCents\n    }\n  }\n": typeof types.GenerateInvoicesDocument,
    "\n  query MpesaTransactions {\n    mpesaTransactions {\n      id\n      transId\n      billRef\n      amountCents\n      msisdn\n      payerName\n      transTime\n      status\n      insertedAt\n    }\n    mySchool {\n      paybill\n      c2bCallbackBaseUrl\n    }\n  }\n": typeof types.MpesaTransactionsDocument,
    "\n  mutation ResolveTxn($id: ID!, $studentId: ID!) {\n    resolveMpesaTransaction(id: $id, studentId: $studentId) {\n      id\n    }\n  }\n": typeof types.ResolveTxnDocument,
    "\n  mutation SimulatePayment($input: SimulatePaymentInput!) {\n    simulateMpesaPayment(input: $input) {\n      transId\n      status\n    }\n  }\n": typeof types.SimulatePaymentDocument,
    "\n  query Payments($search: String, $method: String, $page: Int, $pageSize: Int) {\n    payments(search: $search, method: $method, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        amountCents\n        method\n        source\n        reference\n        paidAt\n        payerName\n        payerPhone\n        student {\n          id\n          admissionNo\n          fullName\n        }\n        recordedBy {\n          name\n        }\n      }\n    }\n  }\n": typeof types.PaymentsDocument,
    "\n  mutation Login($email: String!, $password: String!) {\n    login(email: $email, password: $password) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n": typeof types.LoginDocument,
    "\n  mutation RequestOtp($phone: String!) {\n    requestOtp(phone: $phone)\n  }\n": typeof types.RequestOtpDocument,
    "\n  mutation VerifyOtp($phone: String!, $code: String!) {\n    verifyOtp(phone: $phone, code: $code) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n": typeof types.VerifyOtpDocument,
    "\n  query PlatformSchools {\n    schools {\n      id\n      name\n      code\n      county\n      phone\n      paybill\n    }\n  }\n": typeof types.PlatformSchoolsDocument,
    "\n  mutation CreateSchool($input: CreateSchoolInput!) {\n    createSchool(input: $input) {\n      id\n    }\n  }\n": typeof types.CreateSchoolDocument,
    "\n  query ChildOverview($id: ID!) {\n    childOverview(studentId: $id) {\n      balanceCents\n      resultsWithheld\n      school {\n        name\n        paybill\n      }\n      student {\n        id\n        fullName\n        admissionNo\n        currentStream {\n          name\n        }\n      }\n      statement {\n        id\n        kind\n        amountCents\n        description\n        occurredAt\n        balanceCents\n      }\n      reportCards {\n        id\n        mean\n        meanGrade\n        position\n        outOf\n        exam {\n          name\n          status\n          term {\n            label\n          }\n        }\n        stream {\n          name\n        }\n      }\n    }\n  }\n": typeof types.ChildOverviewDocument,
    "\n  query MyChildren {\n    myChildren {\n      id\n      fullName\n      admissionNo\n      balanceCents\n      currentStream {\n        name\n      }\n    }\n  }\n": typeof types.MyChildrenDocument,
    "\n  fragment CardFields on ReportCard {\n    id\n    total\n    mean\n    meanGrade\n    position\n    outOf\n    classTeacherRemark\n    headTeacherRemark\n    schoolName\n    subjects {\n      subjectId\n      name\n      score\n      grade\n      points\n    }\n    student {\n      admissionNo\n      fullName\n      gender\n    }\n    stream {\n      name\n    }\n    exam {\n      name\n      publishedAt\n      term {\n        label\n      }\n    }\n  }\n": typeof types.CardFieldsFragmentDoc,
    "\n  query StaffReportCard($id: ID!) {\n    reportCard(id: $id) {\n      ...CardFields\n    }\n  }\n": typeof types.StaffReportCardDocument,
    "\n  query ParentReportCard($id: ID!) {\n    portalReportCard(id: $id) {\n      ...CardFields\n    }\n  }\n": typeof types.ParentReportCardDocument,
    "\n  query StaffStatement($id: ID!) {\n    mySchool {\n      name\n      paybill\n      phone\n    }\n    student(id: $id) {\n      admissionNo\n      fullName\n      balanceCents\n      currentStream {\n        name\n      }\n    }\n    statement(studentId: $id) {\n      id\n      kind\n      amountCents\n      description\n      occurredAt\n      balanceCents\n    }\n  }\n": typeof types.StaffStatementDocument,
    "\n  query ParentStatement($id: ID!) {\n    childOverview(studentId: $id) {\n      balanceCents\n      school {\n        name\n        paybill\n        phone\n      }\n      student {\n        admissionNo\n        fullName\n        currentStream {\n          name\n        }\n      }\n      statement {\n        id\n        kind\n        amountCents\n        description\n        occurredAt\n        balanceCents\n      }\n    }\n  }\n": typeof types.ParentStatementDocument,
    "\n  query ClassesSetup {\n    academicYears {\n      id\n      name\n      current\n    }\n    gradeLevels {\n      id\n      name\n      curriculum\n      rank\n      subjects {\n        id\n        code\n      }\n    }\n    subjects {\n      id\n      code\n      name\n    }\n    streams {\n      id\n      name\n      gradeLevel {\n        id\n        name\n      }\n      classTeacher {\n        id\n        name\n      }\n    }\n    staff {\n      id\n      role\n      active\n      user {\n        id\n        name\n      }\n    }\n    teachingAssignments {\n      id\n      user {\n        name\n      }\n      stream {\n        name\n      }\n      subject {\n        name\n      }\n    }\n  }\n": typeof types.ClassesSetupDocument,
    "\n  mutation CreateGrade($input: GradeLevelInput!) {\n    createGradeLevel(input: $input) {\n      id\n    }\n  }\n": typeof types.CreateGradeDocument,
    "\n  mutation CreateSubject($input: SubjectInput!) {\n    createSubject(input: $input) {\n      id\n    }\n  }\n": typeof types.CreateSubjectDocument,
    "\n  mutation SetGradeSubjects($gradeLevelId: ID!, $subjectIds: [ID!]!) {\n    setGradeLevelSubjects(gradeLevelId: $gradeLevelId, subjectIds: $subjectIds) {\n      id\n    }\n  }\n": typeof types.SetGradeSubjectsDocument,
    "\n  mutation CreateStream($input: StreamInput!) {\n    createStream(input: $input) {\n      id\n    }\n  }\n": typeof types.CreateStreamDocument,
    "\n  mutation SetClassTeacher($streamId: ID!, $userId: ID) {\n    setClassTeacher(streamId: $streamId, userId: $userId) {\n      id\n    }\n  }\n": typeof types.SetClassTeacherDocument,
    "\n  mutation AssignTeacher($input: AssignTeacherInput!) {\n    assignTeacher(input: $input) {\n      id\n    }\n  }\n": typeof types.AssignTeacherDocument,
    "\n  query SchoolSettings {\n    mySchool {\n      id\n      name\n      code\n      county\n      phone\n      email\n      paybill\n      smsSenderId\n      withholdResultsOverCents\n    }\n    gradingBands {\n      minScore\n      grade\n      points\n      remark\n    }\n  }\n": typeof types.SchoolSettingsDocument,
    "\n  mutation UpdateSettings($input: SchoolSettingsInput!) {\n    updateSchoolSettings(input: $input) {\n      id\n    }\n  }\n": typeof types.UpdateSettingsDocument,
    "\n  mutation ReplaceBands($bands: [GradingBandInput!]!) {\n    replaceGradingBands(bands: $bands) {\n      id\n    }\n  }\n": typeof types.ReplaceBandsDocument,
    "\n  query Staff {\n    staff {\n      id\n      role\n      active\n      user {\n        id\n        name\n        email\n        phone\n      }\n    }\n  }\n": typeof types.StaffDocument,
    "\n  mutation CreateStaff($input: StaffInput!) {\n    createStaff(input: $input) {\n      id\n    }\n  }\n": typeof types.CreateStaffDocument,
    "\n  mutation DeactivateStaff($id: ID!) {\n    deactivateStaff(id: $id) {\n      id\n    }\n  }\n": typeof types.DeactivateStaffDocument,
    "\n  query AcademicYears {\n    academicYears {\n      id\n      name\n      startsOn\n      endsOn\n      current\n      terms {\n        id\n        number\n        startsOn\n        endsOn\n      }\n    }\n  }\n": typeof types.AcademicYearsDocument,
    "\n  mutation CreateYear($input: AcademicYearInput!) {\n    createAcademicYear(input: $input) {\n      id\n    }\n  }\n": typeof types.CreateYearDocument,
    "\n  mutation CreateTerm($input: TermInput!) {\n    createTerm(input: $input) {\n      id\n    }\n  }\n": typeof types.CreateTermDocument,
    "\n  mutation SetCurrentYear($id: ID!) {\n    setCurrentYear(id: $id) {\n      id\n    }\n  }\n": typeof types.SetCurrentYearDocument,
    "\n  query SmsMessages($kind: String, $page: Int, $pageSize: Int) {\n    smsMessages(kind: $kind, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        to\n        body\n        kind\n        status\n        providerId\n        error\n        insertedAt\n      }\n    }\n  }\n": typeof types.SmsMessagesDocument,
    "\n  query StudentDetail($id: ID!, $withFees: Boolean!, $withResults: Boolean!) {\n    student(id: $id) {\n      id\n      admissionNo\n      fullName\n      firstName\n      lastName\n      gender\n      dateOfBirth\n      status\n      admittedOn\n      upi\n      balanceCents @include(if: $withFees)\n      currentStream {\n        id\n        name\n      }\n      guardians {\n        id\n        relationship\n        primary\n        guardian {\n          id\n          name\n          phone\n          email\n        }\n      }\n      enrolments {\n        id\n        stream {\n          name\n        }\n        academicYear {\n          name\n        }\n      }\n    }\n    statement(studentId: $id) @include(if: $withFees) {\n      id\n      kind\n      amountCents\n      description\n      occurredAt\n      balanceCents\n    }\n    studentHistory(studentId: $id) @include(if: $withResults) {\n      id\n      mean\n      meanGrade\n      position\n      outOf\n      exam {\n        name\n        status\n        term {\n          label\n        }\n      }\n      stream {\n        name\n      }\n    }\n  }\n": typeof types.StudentDetailDocument,
    "\n  mutation LinkGuardian($studentId: ID!, $input: GuardianInput!) {\n    linkGuardian(studentId: $studentId, input: $input) {\n      id\n    }\n  }\n": typeof types.LinkGuardianDocument,
    "\n  mutation UnlinkGuardian($studentId: ID!, $guardianId: ID!) {\n    unlinkGuardian(studentId: $studentId, guardianId: $guardianId) {\n      id\n    }\n  }\n": typeof types.UnlinkGuardianDocument,
    "\n  mutation UpdateStudent($id: ID!, $input: UpdateStudentInput!) {\n    updateStudent(id: $id, input: $input) {\n      id\n    }\n  }\n": typeof types.UpdateStudentDocument,
    "\n  mutation ChangeStream($studentId: ID!, $streamId: ID!) {\n    changeStream(studentId: $studentId, streamId: $streamId) {\n      id\n    }\n  }\n": typeof types.ChangeStreamDocument,
    "\n  mutation ImportStudents($csv: String!, $dryRun: Boolean!) {\n    importStudents(csv: $csv, dryRun: $dryRun) {\n      rows\n      valid\n      created\n      errors {\n        line\n        messages\n      }\n    }\n  }\n": typeof types.ImportStudentsDocument,
    "\n  query Students($search: String, $streamId: ID, $status: String, $page: Int, $pageSize: Int) {\n    students(search: $search, streamId: $streamId, status: $status, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        admissionNo\n        fullName\n        gender\n        status\n        balanceCents\n        currentStream {\n          id\n          name\n        }\n        guardians {\n          primary\n          guardian {\n            name\n            phone\n          }\n        }\n      }\n    }\n  }\n": typeof types.StudentsDocument,
    "\n  mutation AdmitStudent($input: AdmitStudentInput!) {\n    admitStudent(input: $input) {\n      id\n    }\n  }\n": typeof types.AdmitStudentDocument,
    "\n  query Me {\n    me {\n      role\n      permissions\n      user {\n        id\n        name\n        email\n        phone\n        superAdmin\n      }\n      school {\n        id\n        name\n        code\n        paybill\n      }\n      memberships {\n        id\n        role\n        school {\n          id\n          name\n        }\n      }\n    }\n  }\n": typeof types.MeDocument,
    "\n  query Lookups {\n    streams {\n      id\n      name\n      gradeLevel {\n        id\n        name\n      }\n      classTeacher {\n        id\n        name\n      }\n    }\n    terms {\n      id\n      label\n      startsOn\n      endsOn\n    }\n    subjects {\n      id\n      code\n      name\n    }\n  }\n": typeof types.LookupsDocument,
    "\n  query StudentSearch($search: String) {\n    students(search: $search, pageSize: 20) {\n      entries {\n        id\n        admissionNo\n        fullName\n        currentStream {\n          name\n        }\n      }\n    }\n  }\n": typeof types.StudentSearchDocument,
};
const documents: Documents = {
    "\n  mutation Logout($refreshToken: String!) {\n    logout(refreshToken: $refreshToken)\n  }\n": types.LogoutDocument,
    "\n  mutation SwitchSchool($membershipId: ID!) {\n    switchSchool(membershipId: $membershipId) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n": types.SwitchSchoolDocument,
    "\n  mutation RecordPayment($input: PaymentInput!) {\n    recordPayment(input: $input) {\n      id\n      reference\n      amountCents\n    }\n  }\n": types.RecordPaymentDocument,
    "\n  mutation AddAdjustment($input: AdjustmentInput!) {\n    addAdjustment(input: $input)\n  }\n": types.AddAdjustmentDocument,
    "\n  query FinanceSummary {\n    collections {\n      method\n      totalCents\n      count\n    }\n    arrears {\n      balanceCents\n    }\n    mpesaTransactions(status: \"unmatched\") {\n      id\n    }\n    currentTerm {\n      label\n    }\n  }\n": types.FinanceSummaryDocument,
    "\n  query MyClasses {\n    teachingAssignments(mine: true) {\n      id\n      stream {\n        id\n        name\n      }\n      subject {\n        id\n        name\n      }\n    }\n    exams {\n      id\n      name\n      status\n      term {\n        label\n      }\n    }\n  }\n": types.MyClassesDocument,
    "\n  query ExamDetail($id: ID!) {\n    exam(id: $id) {\n      id\n      name\n      status\n      term {\n        label\n        academicYear {\n          id\n        }\n      }\n    }\n    subjects {\n      id\n      code\n      name\n    }\n  }\n": types.ExamDetailDocument,
    "\n  query ExamStreams($yearId: ID) {\n    streams(academicYearId: $yearId) {\n      id\n      name\n      classTeacher {\n        id\n      }\n    }\n  }\n": types.ExamStreamsDocument,
    "\n  query MyAssignments {\n    teachingAssignments(mine: true) {\n      stream {\n        id\n      }\n      subject {\n        id\n      }\n    }\n  }\n": types.MyAssignmentsDocument,
    "\n  query MarksSheet($examId: ID!, $streamId: ID!, $subjectId: ID!) {\n    marksSheet(examId: $examId, streamId: $streamId, subjectId: $subjectId) {\n      locked\n      rows {\n        score\n        student {\n          id\n          admissionNo\n          fullName\n        }\n      }\n    }\n  }\n": types.MarksSheetDocument,
    "\n  mutation EnterMarks($input: EnterMarksInput!) {\n    enterMarks(input: $input) {\n      locked\n    }\n  }\n": types.EnterMarksDocument,
    "\n  query StreamResults($examId: ID!, $streamId: ID!) {\n    streamResults(examId: $examId, streamId: $streamId) {\n      total\n      mean\n      meanGrade\n      position\n      outOf\n      student {\n        id\n        admissionNo\n        fullName\n      }\n      subjects {\n        subjectId\n        code\n        score\n        grade\n      }\n    }\n  }\n": types.StreamResultsDocument,
    "\n  query ReportCards($examId: ID!, $streamId: ID) {\n    reportCards(examId: $examId, streamId: $streamId) {\n      id\n      mean\n      meanGrade\n      position\n      outOf\n      classTeacherRemark\n      headTeacherRemark\n      student {\n        id\n        admissionNo\n        fullName\n      }\n    }\n  }\n": types.ReportCardsDocument,
    "\n  mutation GenerateReportCards($examId: ID!) {\n    generateReportCards(examId: $examId)\n  }\n": types.GenerateReportCardsDocument,
    "\n  mutation PublishExam($examId: ID!) {\n    publishExam(examId: $examId) {\n      id\n      status\n    }\n  }\n": types.PublishExamDocument,
    "\n  mutation UpdateRemarks($id: ID!, $input: RemarksInput!) {\n    updateRemarks(id: $id, input: $input) {\n      id\n      classTeacherRemark\n      headTeacherRemark\n    }\n  }\n": types.UpdateRemarksDocument,
    "\n  query Exams {\n    exams {\n      id\n      name\n      status\n      publishedAt\n      term {\n        id\n        label\n      }\n    }\n  }\n": types.ExamsDocument,
    "\n  mutation CreateExam($input: ExamInput!) {\n    createExam(input: $input) {\n      id\n    }\n  }\n": types.CreateExamDocument,
    "\n  query Arrears($streamId: ID, $minBalanceCents: Cents) {\n    arrears(streamId: $streamId, minBalanceCents: $minBalanceCents) {\n      balanceCents\n      student {\n        id\n        admissionNo\n        fullName\n      }\n      stream {\n        name\n      }\n      contact {\n        name\n        phone\n      }\n    }\n  }\n": types.ArrearsDocument,
    "\n  mutation SendReminders($streamId: ID, $minBalanceCents: Cents) {\n    sendFeeReminders(streamId: $streamId, minBalanceCents: $minBalanceCents)\n  }\n": types.SendRemindersDocument,
    "\n  query FeeStructure($termId: ID!) {\n    feeItems {\n      id\n      name\n    }\n    gradeLevels {\n      id\n      name\n    }\n    feeStructure(termId: $termId) {\n      id\n      amountCents\n      gradeLevel {\n        id\n      }\n      feeItem {\n        id\n      }\n    }\n  }\n": types.FeeStructureDocument,
    "\n  mutation SetFeeLine($input: FeeLineInput!) {\n    setFeeLine(input: $input) {\n      id\n    }\n  }\n": types.SetFeeLineDocument,
    "\n  mutation CreateFeeItem($name: String!) {\n    createFeeItem(name: $name) {\n      id\n    }\n  }\n": types.CreateFeeItemDocument,
    "\n  mutation GenerateInvoices($termId: ID!) {\n    generateInvoices(termId: $termId) {\n      created\n      skipped\n      totalCents\n    }\n  }\n": types.GenerateInvoicesDocument,
    "\n  query MpesaTransactions {\n    mpesaTransactions {\n      id\n      transId\n      billRef\n      amountCents\n      msisdn\n      payerName\n      transTime\n      status\n      insertedAt\n    }\n    mySchool {\n      paybill\n      c2bCallbackBaseUrl\n    }\n  }\n": types.MpesaTransactionsDocument,
    "\n  mutation ResolveTxn($id: ID!, $studentId: ID!) {\n    resolveMpesaTransaction(id: $id, studentId: $studentId) {\n      id\n    }\n  }\n": types.ResolveTxnDocument,
    "\n  mutation SimulatePayment($input: SimulatePaymentInput!) {\n    simulateMpesaPayment(input: $input) {\n      transId\n      status\n    }\n  }\n": types.SimulatePaymentDocument,
    "\n  query Payments($search: String, $method: String, $page: Int, $pageSize: Int) {\n    payments(search: $search, method: $method, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        amountCents\n        method\n        source\n        reference\n        paidAt\n        payerName\n        payerPhone\n        student {\n          id\n          admissionNo\n          fullName\n        }\n        recordedBy {\n          name\n        }\n      }\n    }\n  }\n": types.PaymentsDocument,
    "\n  mutation Login($email: String!, $password: String!) {\n    login(email: $email, password: $password) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n": types.LoginDocument,
    "\n  mutation RequestOtp($phone: String!) {\n    requestOtp(phone: $phone)\n  }\n": types.RequestOtpDocument,
    "\n  mutation VerifyOtp($phone: String!, $code: String!) {\n    verifyOtp(phone: $phone, code: $code) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n": types.VerifyOtpDocument,
    "\n  query PlatformSchools {\n    schools {\n      id\n      name\n      code\n      county\n      phone\n      paybill\n    }\n  }\n": types.PlatformSchoolsDocument,
    "\n  mutation CreateSchool($input: CreateSchoolInput!) {\n    createSchool(input: $input) {\n      id\n    }\n  }\n": types.CreateSchoolDocument,
    "\n  query ChildOverview($id: ID!) {\n    childOverview(studentId: $id) {\n      balanceCents\n      resultsWithheld\n      school {\n        name\n        paybill\n      }\n      student {\n        id\n        fullName\n        admissionNo\n        currentStream {\n          name\n        }\n      }\n      statement {\n        id\n        kind\n        amountCents\n        description\n        occurredAt\n        balanceCents\n      }\n      reportCards {\n        id\n        mean\n        meanGrade\n        position\n        outOf\n        exam {\n          name\n          status\n          term {\n            label\n          }\n        }\n        stream {\n          name\n        }\n      }\n    }\n  }\n": types.ChildOverviewDocument,
    "\n  query MyChildren {\n    myChildren {\n      id\n      fullName\n      admissionNo\n      balanceCents\n      currentStream {\n        name\n      }\n    }\n  }\n": types.MyChildrenDocument,
    "\n  fragment CardFields on ReportCard {\n    id\n    total\n    mean\n    meanGrade\n    position\n    outOf\n    classTeacherRemark\n    headTeacherRemark\n    schoolName\n    subjects {\n      subjectId\n      name\n      score\n      grade\n      points\n    }\n    student {\n      admissionNo\n      fullName\n      gender\n    }\n    stream {\n      name\n    }\n    exam {\n      name\n      publishedAt\n      term {\n        label\n      }\n    }\n  }\n": types.CardFieldsFragmentDoc,
    "\n  query StaffReportCard($id: ID!) {\n    reportCard(id: $id) {\n      ...CardFields\n    }\n  }\n": types.StaffReportCardDocument,
    "\n  query ParentReportCard($id: ID!) {\n    portalReportCard(id: $id) {\n      ...CardFields\n    }\n  }\n": types.ParentReportCardDocument,
    "\n  query StaffStatement($id: ID!) {\n    mySchool {\n      name\n      paybill\n      phone\n    }\n    student(id: $id) {\n      admissionNo\n      fullName\n      balanceCents\n      currentStream {\n        name\n      }\n    }\n    statement(studentId: $id) {\n      id\n      kind\n      amountCents\n      description\n      occurredAt\n      balanceCents\n    }\n  }\n": types.StaffStatementDocument,
    "\n  query ParentStatement($id: ID!) {\n    childOverview(studentId: $id) {\n      balanceCents\n      school {\n        name\n        paybill\n        phone\n      }\n      student {\n        admissionNo\n        fullName\n        currentStream {\n          name\n        }\n      }\n      statement {\n        id\n        kind\n        amountCents\n        description\n        occurredAt\n        balanceCents\n      }\n    }\n  }\n": types.ParentStatementDocument,
    "\n  query ClassesSetup {\n    academicYears {\n      id\n      name\n      current\n    }\n    gradeLevels {\n      id\n      name\n      curriculum\n      rank\n      subjects {\n        id\n        code\n      }\n    }\n    subjects {\n      id\n      code\n      name\n    }\n    streams {\n      id\n      name\n      gradeLevel {\n        id\n        name\n      }\n      classTeacher {\n        id\n        name\n      }\n    }\n    staff {\n      id\n      role\n      active\n      user {\n        id\n        name\n      }\n    }\n    teachingAssignments {\n      id\n      user {\n        name\n      }\n      stream {\n        name\n      }\n      subject {\n        name\n      }\n    }\n  }\n": types.ClassesSetupDocument,
    "\n  mutation CreateGrade($input: GradeLevelInput!) {\n    createGradeLevel(input: $input) {\n      id\n    }\n  }\n": types.CreateGradeDocument,
    "\n  mutation CreateSubject($input: SubjectInput!) {\n    createSubject(input: $input) {\n      id\n    }\n  }\n": types.CreateSubjectDocument,
    "\n  mutation SetGradeSubjects($gradeLevelId: ID!, $subjectIds: [ID!]!) {\n    setGradeLevelSubjects(gradeLevelId: $gradeLevelId, subjectIds: $subjectIds) {\n      id\n    }\n  }\n": types.SetGradeSubjectsDocument,
    "\n  mutation CreateStream($input: StreamInput!) {\n    createStream(input: $input) {\n      id\n    }\n  }\n": types.CreateStreamDocument,
    "\n  mutation SetClassTeacher($streamId: ID!, $userId: ID) {\n    setClassTeacher(streamId: $streamId, userId: $userId) {\n      id\n    }\n  }\n": types.SetClassTeacherDocument,
    "\n  mutation AssignTeacher($input: AssignTeacherInput!) {\n    assignTeacher(input: $input) {\n      id\n    }\n  }\n": types.AssignTeacherDocument,
    "\n  query SchoolSettings {\n    mySchool {\n      id\n      name\n      code\n      county\n      phone\n      email\n      paybill\n      smsSenderId\n      withholdResultsOverCents\n    }\n    gradingBands {\n      minScore\n      grade\n      points\n      remark\n    }\n  }\n": types.SchoolSettingsDocument,
    "\n  mutation UpdateSettings($input: SchoolSettingsInput!) {\n    updateSchoolSettings(input: $input) {\n      id\n    }\n  }\n": types.UpdateSettingsDocument,
    "\n  mutation ReplaceBands($bands: [GradingBandInput!]!) {\n    replaceGradingBands(bands: $bands) {\n      id\n    }\n  }\n": types.ReplaceBandsDocument,
    "\n  query Staff {\n    staff {\n      id\n      role\n      active\n      user {\n        id\n        name\n        email\n        phone\n      }\n    }\n  }\n": types.StaffDocument,
    "\n  mutation CreateStaff($input: StaffInput!) {\n    createStaff(input: $input) {\n      id\n    }\n  }\n": types.CreateStaffDocument,
    "\n  mutation DeactivateStaff($id: ID!) {\n    deactivateStaff(id: $id) {\n      id\n    }\n  }\n": types.DeactivateStaffDocument,
    "\n  query AcademicYears {\n    academicYears {\n      id\n      name\n      startsOn\n      endsOn\n      current\n      terms {\n        id\n        number\n        startsOn\n        endsOn\n      }\n    }\n  }\n": types.AcademicYearsDocument,
    "\n  mutation CreateYear($input: AcademicYearInput!) {\n    createAcademicYear(input: $input) {\n      id\n    }\n  }\n": types.CreateYearDocument,
    "\n  mutation CreateTerm($input: TermInput!) {\n    createTerm(input: $input) {\n      id\n    }\n  }\n": types.CreateTermDocument,
    "\n  mutation SetCurrentYear($id: ID!) {\n    setCurrentYear(id: $id) {\n      id\n    }\n  }\n": types.SetCurrentYearDocument,
    "\n  query SmsMessages($kind: String, $page: Int, $pageSize: Int) {\n    smsMessages(kind: $kind, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        to\n        body\n        kind\n        status\n        providerId\n        error\n        insertedAt\n      }\n    }\n  }\n": types.SmsMessagesDocument,
    "\n  query StudentDetail($id: ID!, $withFees: Boolean!, $withResults: Boolean!) {\n    student(id: $id) {\n      id\n      admissionNo\n      fullName\n      firstName\n      lastName\n      gender\n      dateOfBirth\n      status\n      admittedOn\n      upi\n      balanceCents @include(if: $withFees)\n      currentStream {\n        id\n        name\n      }\n      guardians {\n        id\n        relationship\n        primary\n        guardian {\n          id\n          name\n          phone\n          email\n        }\n      }\n      enrolments {\n        id\n        stream {\n          name\n        }\n        academicYear {\n          name\n        }\n      }\n    }\n    statement(studentId: $id) @include(if: $withFees) {\n      id\n      kind\n      amountCents\n      description\n      occurredAt\n      balanceCents\n    }\n    studentHistory(studentId: $id) @include(if: $withResults) {\n      id\n      mean\n      meanGrade\n      position\n      outOf\n      exam {\n        name\n        status\n        term {\n          label\n        }\n      }\n      stream {\n        name\n      }\n    }\n  }\n": types.StudentDetailDocument,
    "\n  mutation LinkGuardian($studentId: ID!, $input: GuardianInput!) {\n    linkGuardian(studentId: $studentId, input: $input) {\n      id\n    }\n  }\n": types.LinkGuardianDocument,
    "\n  mutation UnlinkGuardian($studentId: ID!, $guardianId: ID!) {\n    unlinkGuardian(studentId: $studentId, guardianId: $guardianId) {\n      id\n    }\n  }\n": types.UnlinkGuardianDocument,
    "\n  mutation UpdateStudent($id: ID!, $input: UpdateStudentInput!) {\n    updateStudent(id: $id, input: $input) {\n      id\n    }\n  }\n": types.UpdateStudentDocument,
    "\n  mutation ChangeStream($studentId: ID!, $streamId: ID!) {\n    changeStream(studentId: $studentId, streamId: $streamId) {\n      id\n    }\n  }\n": types.ChangeStreamDocument,
    "\n  mutation ImportStudents($csv: String!, $dryRun: Boolean!) {\n    importStudents(csv: $csv, dryRun: $dryRun) {\n      rows\n      valid\n      created\n      errors {\n        line\n        messages\n      }\n    }\n  }\n": types.ImportStudentsDocument,
    "\n  query Students($search: String, $streamId: ID, $status: String, $page: Int, $pageSize: Int) {\n    students(search: $search, streamId: $streamId, status: $status, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        admissionNo\n        fullName\n        gender\n        status\n        balanceCents\n        currentStream {\n          id\n          name\n        }\n        guardians {\n          primary\n          guardian {\n            name\n            phone\n          }\n        }\n      }\n    }\n  }\n": types.StudentsDocument,
    "\n  mutation AdmitStudent($input: AdmitStudentInput!) {\n    admitStudent(input: $input) {\n      id\n    }\n  }\n": types.AdmitStudentDocument,
    "\n  query Me {\n    me {\n      role\n      permissions\n      user {\n        id\n        name\n        email\n        phone\n        superAdmin\n      }\n      school {\n        id\n        name\n        code\n        paybill\n      }\n      memberships {\n        id\n        role\n        school {\n          id\n          name\n        }\n      }\n    }\n  }\n": types.MeDocument,
    "\n  query Lookups {\n    streams {\n      id\n      name\n      gradeLevel {\n        id\n        name\n      }\n      classTeacher {\n        id\n        name\n      }\n    }\n    terms {\n      id\n      label\n      startsOn\n      endsOn\n    }\n    subjects {\n      id\n      code\n      name\n    }\n  }\n": types.LookupsDocument,
    "\n  query StudentSearch($search: String) {\n    students(search: $search, pageSize: 20) {\n      entries {\n        id\n        admissionNo\n        fullName\n        currentStream {\n          name\n        }\n      }\n    }\n  }\n": types.StudentSearchDocument,
};

/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 *
 *
 * @example
 * ```ts
 * const query = graphql(`query GetUser($id: ID!) { user(id: $id) { name } }`);
 * ```
 *
 * The query argument is unknown!
 * Please regenerate the types.
 */
export function graphql(source: string): unknown;

/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation Logout($refreshToken: String!) {\n    logout(refreshToken: $refreshToken)\n  }\n"): (typeof documents)["\n  mutation Logout($refreshToken: String!) {\n    logout(refreshToken: $refreshToken)\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation SwitchSchool($membershipId: ID!) {\n    switchSchool(membershipId: $membershipId) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n"): (typeof documents)["\n  mutation SwitchSchool($membershipId: ID!) {\n    switchSchool(membershipId: $membershipId) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation RecordPayment($input: PaymentInput!) {\n    recordPayment(input: $input) {\n      id\n      reference\n      amountCents\n    }\n  }\n"): (typeof documents)["\n  mutation RecordPayment($input: PaymentInput!) {\n    recordPayment(input: $input) {\n      id\n      reference\n      amountCents\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation AddAdjustment($input: AdjustmentInput!) {\n    addAdjustment(input: $input)\n  }\n"): (typeof documents)["\n  mutation AddAdjustment($input: AdjustmentInput!) {\n    addAdjustment(input: $input)\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query FinanceSummary {\n    collections {\n      method\n      totalCents\n      count\n    }\n    arrears {\n      balanceCents\n    }\n    mpesaTransactions(status: \"unmatched\") {\n      id\n    }\n    currentTerm {\n      label\n    }\n  }\n"): (typeof documents)["\n  query FinanceSummary {\n    collections {\n      method\n      totalCents\n      count\n    }\n    arrears {\n      balanceCents\n    }\n    mpesaTransactions(status: \"unmatched\") {\n      id\n    }\n    currentTerm {\n      label\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query MyClasses {\n    teachingAssignments(mine: true) {\n      id\n      stream {\n        id\n        name\n      }\n      subject {\n        id\n        name\n      }\n    }\n    exams {\n      id\n      name\n      status\n      term {\n        label\n      }\n    }\n  }\n"): (typeof documents)["\n  query MyClasses {\n    teachingAssignments(mine: true) {\n      id\n      stream {\n        id\n        name\n      }\n      subject {\n        id\n        name\n      }\n    }\n    exams {\n      id\n      name\n      status\n      term {\n        label\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query ExamDetail($id: ID!) {\n    exam(id: $id) {\n      id\n      name\n      status\n      term {\n        label\n        academicYear {\n          id\n        }\n      }\n    }\n    subjects {\n      id\n      code\n      name\n    }\n  }\n"): (typeof documents)["\n  query ExamDetail($id: ID!) {\n    exam(id: $id) {\n      id\n      name\n      status\n      term {\n        label\n        academicYear {\n          id\n        }\n      }\n    }\n    subjects {\n      id\n      code\n      name\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query ExamStreams($yearId: ID) {\n    streams(academicYearId: $yearId) {\n      id\n      name\n      classTeacher {\n        id\n      }\n    }\n  }\n"): (typeof documents)["\n  query ExamStreams($yearId: ID) {\n    streams(academicYearId: $yearId) {\n      id\n      name\n      classTeacher {\n        id\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query MyAssignments {\n    teachingAssignments(mine: true) {\n      stream {\n        id\n      }\n      subject {\n        id\n      }\n    }\n  }\n"): (typeof documents)["\n  query MyAssignments {\n    teachingAssignments(mine: true) {\n      stream {\n        id\n      }\n      subject {\n        id\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query MarksSheet($examId: ID!, $streamId: ID!, $subjectId: ID!) {\n    marksSheet(examId: $examId, streamId: $streamId, subjectId: $subjectId) {\n      locked\n      rows {\n        score\n        student {\n          id\n          admissionNo\n          fullName\n        }\n      }\n    }\n  }\n"): (typeof documents)["\n  query MarksSheet($examId: ID!, $streamId: ID!, $subjectId: ID!) {\n    marksSheet(examId: $examId, streamId: $streamId, subjectId: $subjectId) {\n      locked\n      rows {\n        score\n        student {\n          id\n          admissionNo\n          fullName\n        }\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation EnterMarks($input: EnterMarksInput!) {\n    enterMarks(input: $input) {\n      locked\n    }\n  }\n"): (typeof documents)["\n  mutation EnterMarks($input: EnterMarksInput!) {\n    enterMarks(input: $input) {\n      locked\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query StreamResults($examId: ID!, $streamId: ID!) {\n    streamResults(examId: $examId, streamId: $streamId) {\n      total\n      mean\n      meanGrade\n      position\n      outOf\n      student {\n        id\n        admissionNo\n        fullName\n      }\n      subjects {\n        subjectId\n        code\n        score\n        grade\n      }\n    }\n  }\n"): (typeof documents)["\n  query StreamResults($examId: ID!, $streamId: ID!) {\n    streamResults(examId: $examId, streamId: $streamId) {\n      total\n      mean\n      meanGrade\n      position\n      outOf\n      student {\n        id\n        admissionNo\n        fullName\n      }\n      subjects {\n        subjectId\n        code\n        score\n        grade\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query ReportCards($examId: ID!, $streamId: ID) {\n    reportCards(examId: $examId, streamId: $streamId) {\n      id\n      mean\n      meanGrade\n      position\n      outOf\n      classTeacherRemark\n      headTeacherRemark\n      student {\n        id\n        admissionNo\n        fullName\n      }\n    }\n  }\n"): (typeof documents)["\n  query ReportCards($examId: ID!, $streamId: ID) {\n    reportCards(examId: $examId, streamId: $streamId) {\n      id\n      mean\n      meanGrade\n      position\n      outOf\n      classTeacherRemark\n      headTeacherRemark\n      student {\n        id\n        admissionNo\n        fullName\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation GenerateReportCards($examId: ID!) {\n    generateReportCards(examId: $examId)\n  }\n"): (typeof documents)["\n  mutation GenerateReportCards($examId: ID!) {\n    generateReportCards(examId: $examId)\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation PublishExam($examId: ID!) {\n    publishExam(examId: $examId) {\n      id\n      status\n    }\n  }\n"): (typeof documents)["\n  mutation PublishExam($examId: ID!) {\n    publishExam(examId: $examId) {\n      id\n      status\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation UpdateRemarks($id: ID!, $input: RemarksInput!) {\n    updateRemarks(id: $id, input: $input) {\n      id\n      classTeacherRemark\n      headTeacherRemark\n    }\n  }\n"): (typeof documents)["\n  mutation UpdateRemarks($id: ID!, $input: RemarksInput!) {\n    updateRemarks(id: $id, input: $input) {\n      id\n      classTeacherRemark\n      headTeacherRemark\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query Exams {\n    exams {\n      id\n      name\n      status\n      publishedAt\n      term {\n        id\n        label\n      }\n    }\n  }\n"): (typeof documents)["\n  query Exams {\n    exams {\n      id\n      name\n      status\n      publishedAt\n      term {\n        id\n        label\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation CreateExam($input: ExamInput!) {\n    createExam(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation CreateExam($input: ExamInput!) {\n    createExam(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query Arrears($streamId: ID, $minBalanceCents: Cents) {\n    arrears(streamId: $streamId, minBalanceCents: $minBalanceCents) {\n      balanceCents\n      student {\n        id\n        admissionNo\n        fullName\n      }\n      stream {\n        name\n      }\n      contact {\n        name\n        phone\n      }\n    }\n  }\n"): (typeof documents)["\n  query Arrears($streamId: ID, $minBalanceCents: Cents) {\n    arrears(streamId: $streamId, minBalanceCents: $minBalanceCents) {\n      balanceCents\n      student {\n        id\n        admissionNo\n        fullName\n      }\n      stream {\n        name\n      }\n      contact {\n        name\n        phone\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation SendReminders($streamId: ID, $minBalanceCents: Cents) {\n    sendFeeReminders(streamId: $streamId, minBalanceCents: $minBalanceCents)\n  }\n"): (typeof documents)["\n  mutation SendReminders($streamId: ID, $minBalanceCents: Cents) {\n    sendFeeReminders(streamId: $streamId, minBalanceCents: $minBalanceCents)\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query FeeStructure($termId: ID!) {\n    feeItems {\n      id\n      name\n    }\n    gradeLevels {\n      id\n      name\n    }\n    feeStructure(termId: $termId) {\n      id\n      amountCents\n      gradeLevel {\n        id\n      }\n      feeItem {\n        id\n      }\n    }\n  }\n"): (typeof documents)["\n  query FeeStructure($termId: ID!) {\n    feeItems {\n      id\n      name\n    }\n    gradeLevels {\n      id\n      name\n    }\n    feeStructure(termId: $termId) {\n      id\n      amountCents\n      gradeLevel {\n        id\n      }\n      feeItem {\n        id\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation SetFeeLine($input: FeeLineInput!) {\n    setFeeLine(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation SetFeeLine($input: FeeLineInput!) {\n    setFeeLine(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation CreateFeeItem($name: String!) {\n    createFeeItem(name: $name) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation CreateFeeItem($name: String!) {\n    createFeeItem(name: $name) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation GenerateInvoices($termId: ID!) {\n    generateInvoices(termId: $termId) {\n      created\n      skipped\n      totalCents\n    }\n  }\n"): (typeof documents)["\n  mutation GenerateInvoices($termId: ID!) {\n    generateInvoices(termId: $termId) {\n      created\n      skipped\n      totalCents\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query MpesaTransactions {\n    mpesaTransactions {\n      id\n      transId\n      billRef\n      amountCents\n      msisdn\n      payerName\n      transTime\n      status\n      insertedAt\n    }\n    mySchool {\n      paybill\n      c2bCallbackBaseUrl\n    }\n  }\n"): (typeof documents)["\n  query MpesaTransactions {\n    mpesaTransactions {\n      id\n      transId\n      billRef\n      amountCents\n      msisdn\n      payerName\n      transTime\n      status\n      insertedAt\n    }\n    mySchool {\n      paybill\n      c2bCallbackBaseUrl\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation ResolveTxn($id: ID!, $studentId: ID!) {\n    resolveMpesaTransaction(id: $id, studentId: $studentId) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation ResolveTxn($id: ID!, $studentId: ID!) {\n    resolveMpesaTransaction(id: $id, studentId: $studentId) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation SimulatePayment($input: SimulatePaymentInput!) {\n    simulateMpesaPayment(input: $input) {\n      transId\n      status\n    }\n  }\n"): (typeof documents)["\n  mutation SimulatePayment($input: SimulatePaymentInput!) {\n    simulateMpesaPayment(input: $input) {\n      transId\n      status\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query Payments($search: String, $method: String, $page: Int, $pageSize: Int) {\n    payments(search: $search, method: $method, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        amountCents\n        method\n        source\n        reference\n        paidAt\n        payerName\n        payerPhone\n        student {\n          id\n          admissionNo\n          fullName\n        }\n        recordedBy {\n          name\n        }\n      }\n    }\n  }\n"): (typeof documents)["\n  query Payments($search: String, $method: String, $page: Int, $pageSize: Int) {\n    payments(search: $search, method: $method, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        amountCents\n        method\n        source\n        reference\n        paidAt\n        payerName\n        payerPhone\n        student {\n          id\n          admissionNo\n          fullName\n        }\n        recordedBy {\n          name\n        }\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation Login($email: String!, $password: String!) {\n    login(email: $email, password: $password) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n"): (typeof documents)["\n  mutation Login($email: String!, $password: String!) {\n    login(email: $email, password: $password) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation RequestOtp($phone: String!) {\n    requestOtp(phone: $phone)\n  }\n"): (typeof documents)["\n  mutation RequestOtp($phone: String!) {\n    requestOtp(phone: $phone)\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation VerifyOtp($phone: String!, $code: String!) {\n    verifyOtp(phone: $phone, code: $code) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n"): (typeof documents)["\n  mutation VerifyOtp($phone: String!, $code: String!) {\n    verifyOtp(phone: $phone, code: $code) {\n      accessToken\n      refreshToken\n      expiresIn\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query PlatformSchools {\n    schools {\n      id\n      name\n      code\n      county\n      phone\n      paybill\n    }\n  }\n"): (typeof documents)["\n  query PlatformSchools {\n    schools {\n      id\n      name\n      code\n      county\n      phone\n      paybill\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation CreateSchool($input: CreateSchoolInput!) {\n    createSchool(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation CreateSchool($input: CreateSchoolInput!) {\n    createSchool(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query ChildOverview($id: ID!) {\n    childOverview(studentId: $id) {\n      balanceCents\n      resultsWithheld\n      school {\n        name\n        paybill\n      }\n      student {\n        id\n        fullName\n        admissionNo\n        currentStream {\n          name\n        }\n      }\n      statement {\n        id\n        kind\n        amountCents\n        description\n        occurredAt\n        balanceCents\n      }\n      reportCards {\n        id\n        mean\n        meanGrade\n        position\n        outOf\n        exam {\n          name\n          status\n          term {\n            label\n          }\n        }\n        stream {\n          name\n        }\n      }\n    }\n  }\n"): (typeof documents)["\n  query ChildOverview($id: ID!) {\n    childOverview(studentId: $id) {\n      balanceCents\n      resultsWithheld\n      school {\n        name\n        paybill\n      }\n      student {\n        id\n        fullName\n        admissionNo\n        currentStream {\n          name\n        }\n      }\n      statement {\n        id\n        kind\n        amountCents\n        description\n        occurredAt\n        balanceCents\n      }\n      reportCards {\n        id\n        mean\n        meanGrade\n        position\n        outOf\n        exam {\n          name\n          status\n          term {\n            label\n          }\n        }\n        stream {\n          name\n        }\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query MyChildren {\n    myChildren {\n      id\n      fullName\n      admissionNo\n      balanceCents\n      currentStream {\n        name\n      }\n    }\n  }\n"): (typeof documents)["\n  query MyChildren {\n    myChildren {\n      id\n      fullName\n      admissionNo\n      balanceCents\n      currentStream {\n        name\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  fragment CardFields on ReportCard {\n    id\n    total\n    mean\n    meanGrade\n    position\n    outOf\n    classTeacherRemark\n    headTeacherRemark\n    schoolName\n    subjects {\n      subjectId\n      name\n      score\n      grade\n      points\n    }\n    student {\n      admissionNo\n      fullName\n      gender\n    }\n    stream {\n      name\n    }\n    exam {\n      name\n      publishedAt\n      term {\n        label\n      }\n    }\n  }\n"): (typeof documents)["\n  fragment CardFields on ReportCard {\n    id\n    total\n    mean\n    meanGrade\n    position\n    outOf\n    classTeacherRemark\n    headTeacherRemark\n    schoolName\n    subjects {\n      subjectId\n      name\n      score\n      grade\n      points\n    }\n    student {\n      admissionNo\n      fullName\n      gender\n    }\n    stream {\n      name\n    }\n    exam {\n      name\n      publishedAt\n      term {\n        label\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query StaffReportCard($id: ID!) {\n    reportCard(id: $id) {\n      ...CardFields\n    }\n  }\n"): (typeof documents)["\n  query StaffReportCard($id: ID!) {\n    reportCard(id: $id) {\n      ...CardFields\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query ParentReportCard($id: ID!) {\n    portalReportCard(id: $id) {\n      ...CardFields\n    }\n  }\n"): (typeof documents)["\n  query ParentReportCard($id: ID!) {\n    portalReportCard(id: $id) {\n      ...CardFields\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query StaffStatement($id: ID!) {\n    mySchool {\n      name\n      paybill\n      phone\n    }\n    student(id: $id) {\n      admissionNo\n      fullName\n      balanceCents\n      currentStream {\n        name\n      }\n    }\n    statement(studentId: $id) {\n      id\n      kind\n      amountCents\n      description\n      occurredAt\n      balanceCents\n    }\n  }\n"): (typeof documents)["\n  query StaffStatement($id: ID!) {\n    mySchool {\n      name\n      paybill\n      phone\n    }\n    student(id: $id) {\n      admissionNo\n      fullName\n      balanceCents\n      currentStream {\n        name\n      }\n    }\n    statement(studentId: $id) {\n      id\n      kind\n      amountCents\n      description\n      occurredAt\n      balanceCents\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query ParentStatement($id: ID!) {\n    childOverview(studentId: $id) {\n      balanceCents\n      school {\n        name\n        paybill\n        phone\n      }\n      student {\n        admissionNo\n        fullName\n        currentStream {\n          name\n        }\n      }\n      statement {\n        id\n        kind\n        amountCents\n        description\n        occurredAt\n        balanceCents\n      }\n    }\n  }\n"): (typeof documents)["\n  query ParentStatement($id: ID!) {\n    childOverview(studentId: $id) {\n      balanceCents\n      school {\n        name\n        paybill\n        phone\n      }\n      student {\n        admissionNo\n        fullName\n        currentStream {\n          name\n        }\n      }\n      statement {\n        id\n        kind\n        amountCents\n        description\n        occurredAt\n        balanceCents\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query ClassesSetup {\n    academicYears {\n      id\n      name\n      current\n    }\n    gradeLevels {\n      id\n      name\n      curriculum\n      rank\n      subjects {\n        id\n        code\n      }\n    }\n    subjects {\n      id\n      code\n      name\n    }\n    streams {\n      id\n      name\n      gradeLevel {\n        id\n        name\n      }\n      classTeacher {\n        id\n        name\n      }\n    }\n    staff {\n      id\n      role\n      active\n      user {\n        id\n        name\n      }\n    }\n    teachingAssignments {\n      id\n      user {\n        name\n      }\n      stream {\n        name\n      }\n      subject {\n        name\n      }\n    }\n  }\n"): (typeof documents)["\n  query ClassesSetup {\n    academicYears {\n      id\n      name\n      current\n    }\n    gradeLevels {\n      id\n      name\n      curriculum\n      rank\n      subjects {\n        id\n        code\n      }\n    }\n    subjects {\n      id\n      code\n      name\n    }\n    streams {\n      id\n      name\n      gradeLevel {\n        id\n        name\n      }\n      classTeacher {\n        id\n        name\n      }\n    }\n    staff {\n      id\n      role\n      active\n      user {\n        id\n        name\n      }\n    }\n    teachingAssignments {\n      id\n      user {\n        name\n      }\n      stream {\n        name\n      }\n      subject {\n        name\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation CreateGrade($input: GradeLevelInput!) {\n    createGradeLevel(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation CreateGrade($input: GradeLevelInput!) {\n    createGradeLevel(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation CreateSubject($input: SubjectInput!) {\n    createSubject(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation CreateSubject($input: SubjectInput!) {\n    createSubject(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation SetGradeSubjects($gradeLevelId: ID!, $subjectIds: [ID!]!) {\n    setGradeLevelSubjects(gradeLevelId: $gradeLevelId, subjectIds: $subjectIds) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation SetGradeSubjects($gradeLevelId: ID!, $subjectIds: [ID!]!) {\n    setGradeLevelSubjects(gradeLevelId: $gradeLevelId, subjectIds: $subjectIds) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation CreateStream($input: StreamInput!) {\n    createStream(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation CreateStream($input: StreamInput!) {\n    createStream(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation SetClassTeacher($streamId: ID!, $userId: ID) {\n    setClassTeacher(streamId: $streamId, userId: $userId) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation SetClassTeacher($streamId: ID!, $userId: ID) {\n    setClassTeacher(streamId: $streamId, userId: $userId) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation AssignTeacher($input: AssignTeacherInput!) {\n    assignTeacher(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation AssignTeacher($input: AssignTeacherInput!) {\n    assignTeacher(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query SchoolSettings {\n    mySchool {\n      id\n      name\n      code\n      county\n      phone\n      email\n      paybill\n      smsSenderId\n      withholdResultsOverCents\n    }\n    gradingBands {\n      minScore\n      grade\n      points\n      remark\n    }\n  }\n"): (typeof documents)["\n  query SchoolSettings {\n    mySchool {\n      id\n      name\n      code\n      county\n      phone\n      email\n      paybill\n      smsSenderId\n      withholdResultsOverCents\n    }\n    gradingBands {\n      minScore\n      grade\n      points\n      remark\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation UpdateSettings($input: SchoolSettingsInput!) {\n    updateSchoolSettings(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation UpdateSettings($input: SchoolSettingsInput!) {\n    updateSchoolSettings(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation ReplaceBands($bands: [GradingBandInput!]!) {\n    replaceGradingBands(bands: $bands) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation ReplaceBands($bands: [GradingBandInput!]!) {\n    replaceGradingBands(bands: $bands) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query Staff {\n    staff {\n      id\n      role\n      active\n      user {\n        id\n        name\n        email\n        phone\n      }\n    }\n  }\n"): (typeof documents)["\n  query Staff {\n    staff {\n      id\n      role\n      active\n      user {\n        id\n        name\n        email\n        phone\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation CreateStaff($input: StaffInput!) {\n    createStaff(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation CreateStaff($input: StaffInput!) {\n    createStaff(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation DeactivateStaff($id: ID!) {\n    deactivateStaff(id: $id) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation DeactivateStaff($id: ID!) {\n    deactivateStaff(id: $id) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query AcademicYears {\n    academicYears {\n      id\n      name\n      startsOn\n      endsOn\n      current\n      terms {\n        id\n        number\n        startsOn\n        endsOn\n      }\n    }\n  }\n"): (typeof documents)["\n  query AcademicYears {\n    academicYears {\n      id\n      name\n      startsOn\n      endsOn\n      current\n      terms {\n        id\n        number\n        startsOn\n        endsOn\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation CreateYear($input: AcademicYearInput!) {\n    createAcademicYear(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation CreateYear($input: AcademicYearInput!) {\n    createAcademicYear(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation CreateTerm($input: TermInput!) {\n    createTerm(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation CreateTerm($input: TermInput!) {\n    createTerm(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation SetCurrentYear($id: ID!) {\n    setCurrentYear(id: $id) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation SetCurrentYear($id: ID!) {\n    setCurrentYear(id: $id) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query SmsMessages($kind: String, $page: Int, $pageSize: Int) {\n    smsMessages(kind: $kind, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        to\n        body\n        kind\n        status\n        providerId\n        error\n        insertedAt\n      }\n    }\n  }\n"): (typeof documents)["\n  query SmsMessages($kind: String, $page: Int, $pageSize: Int) {\n    smsMessages(kind: $kind, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        to\n        body\n        kind\n        status\n        providerId\n        error\n        insertedAt\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query StudentDetail($id: ID!, $withFees: Boolean!, $withResults: Boolean!) {\n    student(id: $id) {\n      id\n      admissionNo\n      fullName\n      firstName\n      lastName\n      gender\n      dateOfBirth\n      status\n      admittedOn\n      upi\n      balanceCents @include(if: $withFees)\n      currentStream {\n        id\n        name\n      }\n      guardians {\n        id\n        relationship\n        primary\n        guardian {\n          id\n          name\n          phone\n          email\n        }\n      }\n      enrolments {\n        id\n        stream {\n          name\n        }\n        academicYear {\n          name\n        }\n      }\n    }\n    statement(studentId: $id) @include(if: $withFees) {\n      id\n      kind\n      amountCents\n      description\n      occurredAt\n      balanceCents\n    }\n    studentHistory(studentId: $id) @include(if: $withResults) {\n      id\n      mean\n      meanGrade\n      position\n      outOf\n      exam {\n        name\n        status\n        term {\n          label\n        }\n      }\n      stream {\n        name\n      }\n    }\n  }\n"): (typeof documents)["\n  query StudentDetail($id: ID!, $withFees: Boolean!, $withResults: Boolean!) {\n    student(id: $id) {\n      id\n      admissionNo\n      fullName\n      firstName\n      lastName\n      gender\n      dateOfBirth\n      status\n      admittedOn\n      upi\n      balanceCents @include(if: $withFees)\n      currentStream {\n        id\n        name\n      }\n      guardians {\n        id\n        relationship\n        primary\n        guardian {\n          id\n          name\n          phone\n          email\n        }\n      }\n      enrolments {\n        id\n        stream {\n          name\n        }\n        academicYear {\n          name\n        }\n      }\n    }\n    statement(studentId: $id) @include(if: $withFees) {\n      id\n      kind\n      amountCents\n      description\n      occurredAt\n      balanceCents\n    }\n    studentHistory(studentId: $id) @include(if: $withResults) {\n      id\n      mean\n      meanGrade\n      position\n      outOf\n      exam {\n        name\n        status\n        term {\n          label\n        }\n      }\n      stream {\n        name\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation LinkGuardian($studentId: ID!, $input: GuardianInput!) {\n    linkGuardian(studentId: $studentId, input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation LinkGuardian($studentId: ID!, $input: GuardianInput!) {\n    linkGuardian(studentId: $studentId, input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation UnlinkGuardian($studentId: ID!, $guardianId: ID!) {\n    unlinkGuardian(studentId: $studentId, guardianId: $guardianId) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation UnlinkGuardian($studentId: ID!, $guardianId: ID!) {\n    unlinkGuardian(studentId: $studentId, guardianId: $guardianId) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation UpdateStudent($id: ID!, $input: UpdateStudentInput!) {\n    updateStudent(id: $id, input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation UpdateStudent($id: ID!, $input: UpdateStudentInput!) {\n    updateStudent(id: $id, input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation ChangeStream($studentId: ID!, $streamId: ID!) {\n    changeStream(studentId: $studentId, streamId: $streamId) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation ChangeStream($studentId: ID!, $streamId: ID!) {\n    changeStream(studentId: $studentId, streamId: $streamId) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation ImportStudents($csv: String!, $dryRun: Boolean!) {\n    importStudents(csv: $csv, dryRun: $dryRun) {\n      rows\n      valid\n      created\n      errors {\n        line\n        messages\n      }\n    }\n  }\n"): (typeof documents)["\n  mutation ImportStudents($csv: String!, $dryRun: Boolean!) {\n    importStudents(csv: $csv, dryRun: $dryRun) {\n      rows\n      valid\n      created\n      errors {\n        line\n        messages\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query Students($search: String, $streamId: ID, $status: String, $page: Int, $pageSize: Int) {\n    students(search: $search, streamId: $streamId, status: $status, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        admissionNo\n        fullName\n        gender\n        status\n        balanceCents\n        currentStream {\n          id\n          name\n        }\n        guardians {\n          primary\n          guardian {\n            name\n            phone\n          }\n        }\n      }\n    }\n  }\n"): (typeof documents)["\n  query Students($search: String, $streamId: ID, $status: String, $page: Int, $pageSize: Int) {\n    students(search: $search, streamId: $streamId, status: $status, page: $page, pageSize: $pageSize) {\n      total\n      entries {\n        id\n        admissionNo\n        fullName\n        gender\n        status\n        balanceCents\n        currentStream {\n          id\n          name\n        }\n        guardians {\n          primary\n          guardian {\n            name\n            phone\n          }\n        }\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  mutation AdmitStudent($input: AdmitStudentInput!) {\n    admitStudent(input: $input) {\n      id\n    }\n  }\n"): (typeof documents)["\n  mutation AdmitStudent($input: AdmitStudentInput!) {\n    admitStudent(input: $input) {\n      id\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query Me {\n    me {\n      role\n      permissions\n      user {\n        id\n        name\n        email\n        phone\n        superAdmin\n      }\n      school {\n        id\n        name\n        code\n        paybill\n      }\n      memberships {\n        id\n        role\n        school {\n          id\n          name\n        }\n      }\n    }\n  }\n"): (typeof documents)["\n  query Me {\n    me {\n      role\n      permissions\n      user {\n        id\n        name\n        email\n        phone\n        superAdmin\n      }\n      school {\n        id\n        name\n        code\n        paybill\n      }\n      memberships {\n        id\n        role\n        school {\n          id\n          name\n        }\n      }\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query Lookups {\n    streams {\n      id\n      name\n      gradeLevel {\n        id\n        name\n      }\n      classTeacher {\n        id\n        name\n      }\n    }\n    terms {\n      id\n      label\n      startsOn\n      endsOn\n    }\n    subjects {\n      id\n      code\n      name\n    }\n  }\n"): (typeof documents)["\n  query Lookups {\n    streams {\n      id\n      name\n      gradeLevel {\n        id\n        name\n      }\n      classTeacher {\n        id\n        name\n      }\n    }\n    terms {\n      id\n      label\n      startsOn\n      endsOn\n    }\n    subjects {\n      id\n      code\n      name\n    }\n  }\n"];
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(source: "\n  query StudentSearch($search: String) {\n    students(search: $search, pageSize: 20) {\n      entries {\n        id\n        admissionNo\n        fullName\n        currentStream {\n          name\n        }\n      }\n    }\n  }\n"): (typeof documents)["\n  query StudentSearch($search: String) {\n    students(search: $search, pageSize: 20) {\n      entries {\n        id\n        admissionNo\n        fullName\n        currentStream {\n          name\n        }\n      }\n    }\n  }\n"];

export function graphql(source: string) {
  return (documents as any)[source] ?? {};
}

export type DocumentType<TDocumentNode extends DocumentNode<any, any>> = TDocumentNode extends DocumentNode<  infer TType,  any>  ? TType  : never;