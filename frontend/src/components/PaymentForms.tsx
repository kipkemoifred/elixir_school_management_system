import {
  ModalForm,
  ProFormDateTimePicker,
  ProFormDigit,
  ProFormSelect,
  ProFormText,
} from '@ant-design/pro-components';
import { Button, message } from 'antd';
import { graphql } from '@/gql';
import { runMutation } from '@/utils/api';
import { money, toCents } from '@/utils/format';
import StudentSelect from './StudentSelect';

const RecordPayment = graphql(`
  mutation RecordPayment($input: PaymentInput!) {
    recordPayment(input: $input) {
      id
      reference
      amountCents
    }
  }
`);

const AddAdjustment = graphql(`
  mutation AddAdjustment($input: AdjustmentInput!) {
    addAdjustment(input: $input)
  }
`);

/** Cash / bank / cheque (or an M-Pesa code received outside the Paybill). */
export function RecordPaymentForm({ studentId, onDone }: { studentId?: string; onDone?: () => void }) {
  return (
    <ModalForm
      title="Record a payment"
      trigger={<Button type="primary">Record payment</Button>}
      modalProps={{ destroyOnHidden: true }}
      initialValues={{ method: 'cash' }}
      onFinish={async (v) => {
        const data = await runMutation(RecordPayment, {
          input: {
            studentId: studentId ?? v.studentId,
            amountCents: toCents(v.amount),
            method: v.method,
            reference: v.reference || null,
            paidAt: v.paidAt ? new Date(v.paidAt).toISOString() : null,
            payerName: v.payerName || null,
          },
        });
        if (data) {
          const p = data.recordPayment;
          message.success(`Saved ${money(p.amountCents)} · receipt ${p.reference}. SMS receipt sent to the parent.`);
          onDone?.();
        }
        return !!data;
      }}
    >
      {!studentId && <StudentSelect />}
      <ProFormDigit name="amount" label="Amount (KES)" min={1} fieldProps={{ precision: 0 }} rules={[{ required: true }]} />
      <ProFormSelect
        name="method"
        label="Method"
        options={[
          { value: 'cash', label: 'Cash' },
          { value: 'bank', label: 'Bank deposit' },
          { value: 'cheque', label: 'Cheque' },
          { value: 'mpesa', label: 'M-Pesa (not via Paybill)' },
        ]}
      />
      <ProFormText
        name="reference"
        label="Reference"
        tooltip="Bank slip, cheque or M-Pesa code. Leave empty for cash and a receipt number is generated."
        placeholder="e.g. slip number"
      />
      <ProFormDateTimePicker name="paidAt" label="Paid at" tooltip="Defaults to now" />
      <ProFormText name="payerName" label="Paid by" />
    </ModalForm>
  );
}

/** Bursary, waiver, discount (reduces balance) or an extra charge. */
export function AdjustmentForm({ studentId, onDone }: { studentId: string; onDone?: () => void }) {
  return (
    <ModalForm
      title="Fee adjustment"
      trigger={<Button>Bursary / discount / charge</Button>}
      modalProps={{ destroyOnHidden: true }}
      initialValues={{ direction: 'credit' }}
      onFinish={async (v) => {
        const cents = toCents(v.amount) * (v.direction === 'credit' ? -1 : 1);
        const data = await runMutation(
          AddAdjustment,
          { input: { studentId, amountCents: cents, description: v.description } },
          'Adjustment saved',
        );
        if (data) onDone?.();
        return !!data;
      }}
    >
      <ProFormSelect
        name="direction"
        label="Type"
        options={[
          { value: 'credit', label: 'Reduce balance (bursary, waiver, discount)' },
          { value: 'charge', label: 'Add a charge (e.g. damaged book)' },
        ]}
      />
      <ProFormDigit name="amount" label="Amount (KES)" min={1} fieldProps={{ precision: 0 }} rules={[{ required: true }]} />
      <ProFormText
        name="description"
        label="Reason (shows on the statement)"
        rules={[{ required: true }]}
        placeholder="e.g. Bursary – CDF"
      />
    </ModalForm>
  );
}
