import { PrinterOutlined } from '@ant-design/icons';
import { useQuery } from '@apollo/client/react';
import { useAccess, useParams } from '@umijs/max';
import { Button, Result, Spin } from 'antd';
import { graphql } from '@/gql';
import { date, dateTime, money } from '@/utils/format';
import styles from '../print.less';

const StaffStatement = graphql(`
  query StaffStatement($id: ID!) {
    mySchool {
      name
      paybill
      phone
    }
    student(id: $id) {
      admissionNo
      fullName
      balanceCents
      currentStream {
        name
      }
    }
    statement(studentId: $id) {
      id
      kind
      amountCents
      description
      occurredAt
      balanceCents
    }
  }
`);

const ParentStatement = graphql(`
  query ParentStatement($id: ID!) {
    childOverview(studentId: $id) {
      balanceCents
      school {
        name
        paybill
        phone
      }
      student {
        admissionNo
        fullName
        currentStream {
          name
        }
      }
      statement {
        id
        kind
        amountCents
        description
        occurredAt
        balanceCents
      }
    }
  }
`);

export default function PrintStatement() {
  const { id = '' } = useParams();
  const access = useAccess();
  const asParent = access.canPortal && !access.isStaff;
  const staff = useQuery(StaffStatement, { variables: { id }, skip: asParent });
  const parent = useQuery(ParentStatement, { variables: { id }, skip: !asParent });

  const error = asParent ? parent.error : staff.error;
  const view = asParent
    ? parent.data && {
        school: parent.data.childOverview.school,
        student: parent.data.childOverview.student,
        balance: parent.data.childOverview.balanceCents,
        entries: parent.data.childOverview.statement,
      }
    : staff.data && {
        school: staff.data.mySchool,
        student: staff.data.student,
        balance: staff.data.student.balanceCents ?? 0,
        entries: staff.data.statement,
      };

  if (error) return <Result status="404" title="Statement not available" subTitle={error.message} />;
  if (!view) return <Spin style={{ display: 'block', marginTop: 120 }} />;

  return (
    <>
      <div className={styles.toolbar}>
        <Button icon={<PrinterOutlined />} type="primary" onClick={() => window.print()}>
          Print / save as PDF
        </Button>
      </div>
      <div className={styles.sheet}>
        <h1>{view.school.name.toUpperCase()}</h1>
        <h2>Fee statement as at {date(new Date().toISOString())}</h2>
        <div className={styles.meta}>
          <div>
            <b>Name:</b> {view.student.fullName}
          </div>
          <div>
            <b>Adm. no.:</b> {view.student.admissionNo}
          </div>
          <div>
            <b>Class:</b> {view.student.currentStream?.name ?? '—'}
          </div>
          <div>
            <b>Balance:</b> {money(view.balance)}
          </div>
        </div>
        <table className={styles.grid}>
          <thead>
            <tr>
              <th>Date</th>
              <th>Details</th>
              <th className={styles.num}>Charge</th>
              <th className={styles.num}>Paid / credit</th>
              <th className={styles.num}>Balance</th>
            </tr>
          </thead>
          <tbody>
            {view.entries.map((e) => (
              <tr key={e.id}>
                <td>{dateTime(e.occurredAt)}</td>
                <td>{e.description}</td>
                <td className={styles.num}>{e.amountCents > 0 ? money(e.amountCents) : ''}</td>
                <td className={styles.num}>{e.amountCents < 0 ? money(-e.amountCents) : ''}</td>
                <td className={styles.num}>{money(e.balanceCents)}</td>
              </tr>
            ))}
          </tbody>
        </table>
        {view.school.paybill && (
          <p>
            <b>How to pay:</b> M-Pesa → Lipa na M-Pesa → Paybill <b>{view.school.paybill}</b>, Account number{' '}
            <b>{view.student.admissionNo}</b>.
          </p>
        )}
        <div className={styles.footer}>{view.school.phone ? `Enquiries: ${view.school.phone}` : ''}</div>
      </div>
    </>
  );
}
