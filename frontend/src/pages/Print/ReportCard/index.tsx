import { PrinterOutlined } from '@ant-design/icons';
import { useQuery } from '@apollo/client/react';
import { useAccess, useParams } from '@umijs/max';
import { Button, Result, Spin } from 'antd';
import { graphql } from '@/gql';
import { date } from '@/utils/format';
import styles from '../print.less';

const CardFields = graphql(`
  fragment CardFields on ReportCard {
    id
    total
    mean
    meanGrade
    position
    outOf
    classTeacherRemark
    headTeacherRemark
    schoolName
    subjects {
      subjectId
      name
      score
      grade
      points
    }
    student {
      admissionNo
      fullName
      gender
    }
    stream {
      name
    }
    exam {
      name
      publishedAt
      term {
        label
      }
    }
  }
`);

const StaffCard = graphql(`
  query StaffReportCard($id: ID!) {
    reportCard(id: $id) {
      ...CardFields
    }
  }
`);

const ParentCard = graphql(`
  query ParentReportCard($id: ID!) {
    portalReportCard(id: $id) {
      ...CardFields
    }
  }
`);

export default function PrintReportCard() {
  const { id = '' } = useParams();
  const access = useAccess();
  const asParent = access.canPortal && !access.isStaff;
  const staff = useQuery(StaffCard, { variables: { id }, skip: asParent });
  const parent = useQuery(ParentCard, { variables: { id }, skip: !asParent });
  const raw = asParent ? parent.data?.portalReportCard : staff.data?.reportCard;
  const error = asParent ? parent.error : staff.error;

  if (error) return <Result status="404" title="Report card not available" subTitle={error.message} />;
  if (!raw) return <Spin style={{ display: 'block', marginTop: 120 }} />;

  // Unmask the fragment (codegen fragment masking).
  const c = raw as unknown as {
    total: number;
    mean: number;
    meanGrade: string;
    position: number;
    outOf: number;
    classTeacherRemark?: string | null;
    headTeacherRemark?: string | null;
    schoolName: string;
    subjects: { subjectId: string; name: string; score?: number | null; grade?: string | null; points?: number | null }[];
    student: { admissionNo: string; fullName: string; gender?: string | null };
    stream: { name: string };
    exam: { name: string; publishedAt?: string | null; term: { label: string } };
  };

  return (
    <>
      <div className={styles.toolbar}>
        <Button icon={<PrinterOutlined />} type="primary" onClick={() => window.print()}>
          Print / save as PDF
        </Button>
      </div>
      <div className={styles.sheet}>
        <h1>{c.schoolName.toUpperCase()}</h1>
        <h2>
          Learner's Report — {c.exam.name}, {c.exam.term.label}
        </h2>
        <div className={styles.meta}>
          <div>
            <b>Name:</b> {c.student.fullName}
          </div>
          <div>
            <b>Adm. no.:</b> {c.student.admissionNo}
          </div>
          <div>
            <b>Class:</b> {c.stream.name}
          </div>
          <div>
            <b>Position:</b> {c.position} out of {c.outOf}
          </div>
        </div>
        <table className={styles.grid}>
          <thead>
            <tr>
              <th>Subject</th>
              <th className={styles.num}>Score (%)</th>
              <th>Level / grade</th>
              <th className={styles.num}>Points</th>
            </tr>
          </thead>
          <tbody>
            {c.subjects.map((s) => (
              <tr key={s.subjectId}>
                <td>{s.name}</td>
                <td className={styles.num}>{s.score ?? '—'}</td>
                <td>{s.grade ?? '—'}</td>
                <td className={styles.num}>{s.points ?? '—'}</td>
              </tr>
            ))}
            <tr>
              <th>Total / mean</th>
              <th className={styles.num}>
                {c.total} / {c.mean}%
              </th>
              <th>{c.meanGrade}</th>
              <th />
            </tr>
          </tbody>
        </table>
        <b>Class teacher's remarks</b>
        <div className={styles.remark}>{c.classTeacherRemark}</div>
        <b>Head teacher's remarks</b>
        <div className={styles.remark}>{c.headTeacherRemark}</div>
        <div className={styles.footer}>
          {c.exam.publishedAt ? `Published ${date(c.exam.publishedAt)}` : 'DRAFT — not yet published'} · Printed{' '}
          {date(new Date().toISOString())}
        </div>
      </div>
    </>
  );
}
