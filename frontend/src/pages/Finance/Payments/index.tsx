import type { ActionType, ProColumns } from '@ant-design/pro-components';
import { PageContainer, ProTable } from '@ant-design/pro-components';
import { Link, useAccess } from '@umijs/max';
import { Tag } from 'antd';
import { useRef } from 'react';
import { RecordPaymentForm } from '@/components/PaymentForms';
import { graphql } from '@/gql';
import type { PaymentsQuery } from '@/gql/graphql';
import { fetchQuery } from '@/utils/api';
import { dateTime, money } from '@/utils/format';

const Payments = graphql(`
  query Payments($search: String, $method: String, $page: Int, $pageSize: Int) {
    payments(search: $search, method: $method, page: $page, pageSize: $pageSize) {
      total
      entries {
        id
        amountCents
        method
        source
        reference
        paidAt
        payerName
        payerPhone
        student {
          id
          admissionNo
          fullName
        }
        recordedBy {
          name
        }
      }
    }
  }
`);

type Row = PaymentsQuery['payments']['entries'][number];

const METHOD_COLORS: Record<string, string> = { mpesa: 'green', bank: 'blue', cash: 'gold', cheque: 'purple' };

export default function PaymentsPage() {
  const access = useAccess();
  const actionRef = useRef<ActionType>(null);

  const columns: ProColumns<Row>[] = [
    { title: 'Search', dataIndex: 'search', hideInTable: true, fieldProps: { placeholder: 'Reference, name or adm. no.' } },
    { title: 'Date', dataIndex: 'paidAt', search: false, render: (_, r) => dateTime(r.paidAt) },
    {
      title: 'Student',
      search: false,
      render: (_, r) => <Link to={`/students/${r.student.id}`}>{`${r.student.admissionNo} · ${r.student.fullName}`}</Link>,
    },
    { title: 'Amount', dataIndex: 'amountCents', search: false, align: 'right', render: (_, r) => money(r.amountCents) },
    {
      title: 'Method',
      dataIndex: 'method',
      valueType: 'select',
      valueEnum: { mpesa: 'M-Pesa', bank: 'Bank', cash: 'Cash', cheque: 'Cheque' },
      render: (_, r) => (
        <Tag color={METHOD_COLORS[r.method]}>
          {r.method.toUpperCase()}
          {r.source === 'c2b' ? ' · Paybill' : ''}
        </Tag>
      ),
    },
    { title: 'Reference', dataIndex: 'reference', search: false, copyable: true },
    { title: 'Paid by', search: false, render: (_, r) => r.payerName ?? '—' },
    { title: 'Recorded by', search: false, render: (_, r) => r.recordedBy?.name ?? (r.source === 'c2b' ? 'Automatic' : '—') },
  ];

  return (
    <PageContainer content="Every payment is posted to the student's ledger and the parent gets an SMS receipt. Payments are never edited or deleted; use an adjustment to correct a mistake.">
      <ProTable<Row>
        rowKey="id"
        actionRef={actionRef}
        columns={columns}
        pagination={{ defaultPageSize: 20 }}
        request={async (p) => {
          const data = await fetchQuery(Payments, {
            search: p.search || null,
            method: p.method || null,
            page: p.current,
            pageSize: p.pageSize,
          });
          return { data: data.payments.entries, total: data.payments.total, success: true };
        }}
        toolBarRender={() =>
          access.canManageFinance ? [<RecordPaymentForm key="pay" onDone={() => actionRef.current?.reload()} />] : []
        }
      />
    </PageContainer>
  );
}
