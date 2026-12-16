import { Table, Tag } from 'antd';
import { balanceColor, dateTime, money } from '@/utils/format';

const KIND: Record<string, { label: string; color: string }> = {
  opening_balance: { label: 'Brought forward', color: 'default' },
  invoice: { label: 'Invoice', color: 'blue' },
  payment: { label: 'Payment', color: 'green' },
  adjustment: { label: 'Adjustment', color: 'purple' },
};

type Entry = {
  id: string;
  kind: string;
  amountCents: number;
  description: string;
  occurredAt: string;
  balanceCents: number;
};

/** Ledger with running balance: charges in one column, credits in the other. */
export default function Statement({ entries, print = false }: { entries: Entry[]; print?: boolean }) {
  return (
    <Table<Entry>
      rowKey="id"
      size="small"
      pagination={print ? false : { pageSize: 15 }}
      dataSource={entries}
      columns={[
        { title: 'Date', dataIndex: 'occurredAt', render: (v) => dateTime(v) },
        {
          title: 'Type',
          dataIndex: 'kind',
          render: (k: string) => <Tag color={KIND[k]?.color}>{KIND[k]?.label ?? k}</Tag>,
        },
        { title: 'Details', dataIndex: 'description' },
        {
          title: 'Charge',
          align: 'right',
          render: (_, e) => (e.amountCents > 0 ? money(e.amountCents) : ''),
        },
        {
          title: 'Paid / credit',
          align: 'right',
          render: (_, e) => (e.amountCents < 0 ? money(-e.amountCents) : ''),
        },
        {
          title: 'Balance',
          dataIndex: 'balanceCents',
          align: 'right',
          render: (v: number) => <strong style={{ color: balanceColor(v) }}>{money(v)}</strong>,
        },
      ]}
    />
  );
}
