import { PlusOutlined, UploadOutlined } from '@ant-design/icons';
import type { ActionType, ProColumns } from '@ant-design/pro-components';
import {
  ModalForm,
  PageContainer,
  ProFormDatePicker,
  ProFormGroup,
  ProFormSelect,
  ProFormText,
  ProTable,
} from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { Link, history, useAccess } from '@umijs/max';
import { Button, Tag, Typography } from 'antd';
import { useRef } from 'react';
import { graphql } from '@/gql';
import type { StudentsQuery } from '@/gql/graphql';
import { LookupsQuery } from '@/queries';
import { fetchQuery, runMutation } from '@/utils/api';
import { balanceColor, money } from '@/utils/format';

const Students = graphql(`
  query Students($search: String, $streamId: ID, $status: String, $page: Int, $pageSize: Int) {
    students(search: $search, streamId: $streamId, status: $status, page: $page, pageSize: $pageSize) {
      total
      entries {
        id
        admissionNo
        fullName
        gender
        status
        balanceCents
        currentStream {
          id
          name
        }
        guardians {
          primary
          guardian {
            name
            phone
          }
        }
      }
    }
  }
`);

const AdmitStudent = graphql(`
  mutation AdmitStudent($input: AdmitStudentInput!) {
    admitStudent(input: $input) {
      id
    }
  }
`);

type Row = StudentsQuery['students']['entries'][number];

export function AdmitStudentForm({ onDone }: { onDone?: () => void }) {
  const lookups = useQuery(LookupsQuery);

  return (
    <ModalForm
      title="Admit a student"
      trigger={
        <Button type="primary" icon={<PlusOutlined />}>
          Admit student
        </Button>
      }
      modalProps={{ destroyOnHidden: true }}
      onFinish={async (v) => {
        const data = await runMutation(
          AdmitStudent,
          {
            input: {
              admissionNo: v.admissionNo,
              firstName: v.firstName,
              lastName: v.lastName,
              gender: v.gender,
              dateOfBirth: v.dateOfBirth || null,
              streamId: v.streamId,
              guardian: v.guardianName
                ? { name: v.guardianName, phone: v.guardianPhone, relationship: v.relationship }
                : null,
            },
          },
          'Student admitted',
        );
        if (data) {
          onDone?.();
          history.push(`/students/${data.admitStudent.id}`);
        }
        return !!data;
      }}
    >
      <ProFormGroup>
        <ProFormText
          name="admissionNo"
          label="Admission no."
          tooltip="Parents use this as the M-Pesa account number"
          rules={[{ required: true }]}
          width="sm"
        />
        <ProFormText name="firstName" label="First name" rules={[{ required: true }]} width="sm" />
        <ProFormText name="lastName" label="Last name" rules={[{ required: true }]} width="sm" />
      </ProFormGroup>
      <ProFormGroup>
        <ProFormSelect
          name="gender"
          label="Gender"
          width="sm"
          options={[
            { value: 'male', label: 'Male' },
            { value: 'female', label: 'Female' },
          ]}
        />
        <ProFormDatePicker name="dateOfBirth" label="Date of birth" width="sm" />
        <ProFormSelect
          name="streamId"
          label="Class / stream"
          width="sm"
          rules={[{ required: true }]}
          options={(lookups.data?.streams ?? []).map((s) => ({ value: s.id, label: s.name }))}
        />
      </ProFormGroup>
      <Typography.Title level={5}>Parent / guardian</Typography.Title>
      <ProFormGroup>
        <ProFormText name="guardianName" label="Name" width="sm" />
        <ProFormText
          name="guardianPhone"
          label="Phone"
          width="sm"
          placeholder="0712345678"
          tooltip="Receipts, reminders, results and the parent-portal login code go here"
        />
        <ProFormSelect
          name="relationship"
          label="Relationship"
          width="sm"
          initialValue="parent"
          options={['mother', 'father', 'guardian', 'parent'].map((r) => ({ value: r, label: r }))}
        />
      </ProFormGroup>
    </ModalForm>
  );
}

export default function StudentsPage() {
  const access = useAccess();
  const actionRef = useRef<ActionType>(null);
  const lookups = useQuery(LookupsQuery);

  const columns: ProColumns<Row>[] = [
    { title: 'Search', dataIndex: 'search', hideInTable: true, fieldProps: { placeholder: 'Name or admission no.' } },
    {
      title: 'Adm. no.',
      dataIndex: 'admissionNo',
      search: false,
      render: (_, r) => <Link to={`/students/${r.id}`}>{r.admissionNo}</Link>,
    },
    { title: 'Name', dataIndex: 'fullName', search: false, render: (_, r) => <Link to={`/students/${r.id}`}>{r.fullName}</Link> },
    {
      title: 'Class',
      dataIndex: 'streamId',
      valueType: 'select',
      fieldProps: { options: (lookups.data?.streams ?? []).map((s) => ({ value: s.id, label: s.name })) },
      render: (_, r) => r.currentStream?.name ?? <Tag>Not enrolled this year</Tag>,
    },
    {
      title: 'Parent / guardian',
      search: false,
      render: (_, r) => {
        const g = r.guardians.find((x) => x.primary) ?? r.guardians[0];
        return g ? `${g.guardian.name} · ${g.guardian.phone}` : '—';
      },
    },
    {
      title: 'Balance',
      dataIndex: 'balanceCents',
      search: false,
      hideInTable: !access.canFinance,
      align: 'right',
      render: (_, r) => <span style={{ color: balanceColor(r.balanceCents) }}>{money(r.balanceCents)}</span>,
    },
    {
      title: 'Status',
      dataIndex: 'status',
      valueType: 'select',
      initialValue: 'active',
      valueEnum: {
        active: { text: 'Active', status: 'Success' },
        transferred: { text: 'Transferred', status: 'Default' },
        graduated: { text: 'Graduated', status: 'Default' },
        suspended: { text: 'Suspended', status: 'Warning' },
      },
    },
  ];

  return (
    <PageContainer>
      <ProTable<Row>
        rowKey="id"
        actionRef={actionRef}
        columns={columns}
        pagination={{ defaultPageSize: 20, showSizeChanger: true }}
        request={async (params) => {
          const data = await fetchQuery(Students, {
            search: params.search || null,
            streamId: params.streamId || null,
            status: params.status || null,
            page: params.current,
            pageSize: params.pageSize,
          });
          return { data: data.students.entries, total: data.students.total, success: true };
        }}
        toolBarRender={() =>
          access.canManageStudents
            ? [
                <Link key="import" to="/students/import">
                  <Button icon={<UploadOutlined />}>Import from Excel/CSV</Button>
                </Link>,
                <AdmitStudentForm key="admit" onDone={() => actionRef.current?.reload()} />,
              ]
            : []
        }
      />
    </PageContainer>
  );
}
