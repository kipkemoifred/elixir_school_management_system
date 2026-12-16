import { PrinterOutlined } from '@ant-design/icons';
import {
  ModalForm,
  PageContainer,
  ProCard,
  ProDescriptions,
  ProFormSelect,
  ProFormText,
} from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { Link, useAccess, useParams } from '@umijs/max';
import { Button, Popconfirm, Space, Statistic, Table, Tabs, Tag } from 'antd';
import { AdjustmentForm, RecordPaymentForm } from '@/components/PaymentForms';
import ResultsHistory from '@/components/ResultsHistory';
import Statement from '@/components/Statement';
import { graphql } from '@/gql';
import { LookupsQuery } from '@/queries';
import { runMutation } from '@/utils/api';
import { balanceColor, date, money } from '@/utils/format';

const StudentDetail = graphql(`
  query StudentDetail($id: ID!, $withFees: Boolean!, $withResults: Boolean!) {
    student(id: $id) {
      id
      admissionNo
      fullName
      firstName
      lastName
      gender
      dateOfBirth
      status
      admittedOn
      upi
      balanceCents @include(if: $withFees)
      currentStream {
        id
        name
      }
      guardians {
        id
        relationship
        primary
        guardian {
          id
          name
          phone
          email
        }
      }
      enrolments {
        id
        stream {
          name
        }
        academicYear {
          name
        }
      }
    }
    statement(studentId: $id) @include(if: $withFees) {
      id
      kind
      amountCents
      description
      occurredAt
      balanceCents
    }
    studentHistory(studentId: $id) @include(if: $withResults) {
      id
      mean
      meanGrade
      position
      outOf
      exam {
        name
        status
        term {
          label
        }
      }
      stream {
        name
      }
    }
  }
`);

const LinkGuardian = graphql(`
  mutation LinkGuardian($studentId: ID!, $input: GuardianInput!) {
    linkGuardian(studentId: $studentId, input: $input) {
      id
    }
  }
`);

const UnlinkGuardian = graphql(`
  mutation UnlinkGuardian($studentId: ID!, $guardianId: ID!) {
    unlinkGuardian(studentId: $studentId, guardianId: $guardianId) {
      id
    }
  }
`);

const UpdateStudent = graphql(`
  mutation UpdateStudent($id: ID!, $input: UpdateStudentInput!) {
    updateStudent(id: $id, input: $input) {
      id
    }
  }
`);

const ChangeStream = graphql(`
  mutation ChangeStream($studentId: ID!, $streamId: ID!) {
    changeStream(studentId: $studentId, streamId: $streamId) {
      id
    }
  }
`);

export default function StudentDetailPage() {
  const { id = '' } = useParams();
  const access = useAccess();
  const lookups = useQuery(LookupsQuery);
  const { data, refetch, loading } = useQuery(StudentDetail, {
    variables: { id, withFees: access.canFinance, withResults: access.canResults },
  });
  const s = data?.student;
  const reload = () => refetch();

  return (
    <PageContainer
      loading={loading && !data}
      title={s ? `${s.fullName}` : 'Student'}
      subTitle={s ? `${s.admissionNo} · ${s.currentStream?.name ?? 'not enrolled this year'}` : undefined}
      tags={s ? <Tag color={s.status === 'active' ? 'green' : 'default'}>{s.status}</Tag> : undefined}
      extra={
        s && access.canManageStudents
          ? [
              <ModalForm
                key="edit"
                title="Edit student"
                trigger={<Button>Edit</Button>}
                initialValues={{ ...s, streamId: s.currentStream?.id }}
                modalProps={{ destroyOnHidden: true }}
                onFinish={async (v) => {
                  const ok = await runMutation(
                    UpdateStudent,
                    {
                      id,
                      input: {
                        admissionNo: v.admissionNo,
                        firstName: v.firstName,
                        lastName: v.lastName,
                        gender: v.gender,
                        status: v.status,
                        upi: v.upi || null,
                      },
                    },
                    'Saved',
                  );
                  if (ok && v.streamId && v.streamId !== s.currentStream?.id) {
                    await runMutation(ChangeStream, { studentId: id, streamId: v.streamId }, 'Class changed');
                  }
                  reload();
                  return !!ok;
                }}
              >
                <ProFormText name="admissionNo" label="Admission no." rules={[{ required: true }]} />
                <ProFormText name="firstName" label="First name" rules={[{ required: true }]} />
                <ProFormText name="lastName" label="Last name" rules={[{ required: true }]} />
                <ProFormSelect name="gender" label="Gender" options={['male', 'female']} />
                <ProFormText name="upi" label="UPI / NEMIS no." />
                <ProFormSelect
                  name="streamId"
                  label="Class this year"
                  options={(lookups.data?.streams ?? []).map((x) => ({ value: x.id, label: x.name }))}
                />
                <ProFormSelect name="status" label="Status" options={['active', 'transferred', 'graduated', 'suspended']} />
              </ModalForm>,
            ]
          : []
      }
    >
      {s && (
        <Tabs
          items={[
            {
              key: 'profile',
              label: 'Profile & parents',
              children: (
                <Space direction="vertical" style={{ width: '100%' }} size="middle">
                  <ProCard>
                    <ProDescriptions column={{ xs: 1, sm: 2, md: 3 }}>
                      <ProDescriptions.Item label="Gender">{s.gender ?? '—'}</ProDescriptions.Item>
                      <ProDescriptions.Item label="Date of birth">{date(s.dateOfBirth)}</ProDescriptions.Item>
                      <ProDescriptions.Item label="Admitted">{date(s.admittedOn)}</ProDescriptions.Item>
                      <ProDescriptions.Item label="UPI">{s.upi ?? '—'}</ProDescriptions.Item>
                      <ProDescriptions.Item label="Class history">
                        {s.enrolments.map((e) => `${e.academicYear.name}: ${e.stream.name}`).join(' · ')}
                      </ProDescriptions.Item>
                    </ProDescriptions>
                  </ProCard>
                  <ProCard
                    title="Parents / guardians"
                    extra={
                      access.canManageStudents && (
                        <ModalForm
                          title="Add parent / guardian"
                          trigger={<Button size="small">Add</Button>}
                          modalProps={{ destroyOnHidden: true }}
                          onFinish={async (v) => {
                            const ok = await runMutation(
                              LinkGuardian,
                              { studentId: id, input: { name: v.name, phone: v.phone, relationship: v.relationship } },
                              'Guardian added',
                            );
                            reload();
                            return !!ok;
                          }}
                        >
                          <ProFormText name="name" label="Name" rules={[{ required: true }]} />
                          <ProFormText name="phone" label="Phone" rules={[{ required: true }]} placeholder="0712345678" />
                          <ProFormSelect
                            name="relationship"
                            label="Relationship"
                            initialValue="parent"
                            options={['mother', 'father', 'guardian', 'parent']}
                          />
                        </ModalForm>
                      )
                    }
                  >
                    <Table
                      rowKey="id"
                      size="small"
                      pagination={false}
                      dataSource={s.guardians}
                      columns={[
                        { title: 'Name', render: (_, g) => g.guardian.name },
                        { title: 'Phone', render: (_, g) => g.guardian.phone },
                        { title: 'Relationship', dataIndex: 'relationship' },
                        { title: '', render: (_, g) => (g.primary ? <Tag color="blue">Gets SMS</Tag> : null) },
                        {
                          title: '',
                          render: (_, g) =>
                            access.canManageStudents && (
                              <Popconfirm
                                title="Remove this guardian from the student?"
                                onConfirm={async () => {
                                  await runMutation(UnlinkGuardian, { studentId: id, guardianId: g.guardian.id }, 'Removed');
                                  reload();
                                }}
                              >
                                <a>Remove</a>
                              </Popconfirm>
                            ),
                        },
                      ]}
                    />
                  </ProCard>
                </Space>
              ),
            },
            ...(access.canFinance
              ? [
                  {
                    key: 'fees',
                    label: 'Fees',
                    children: (
                      <ProCard
                        title={
                          <Statistic
                            title="Balance"
                            value={money(s.balanceCents)}
                            valueStyle={{ color: balanceColor(s.balanceCents) }}
                          />
                        }
                        extra={
                          <Space wrap>
                            {access.canManageFinance && <RecordPaymentForm studentId={id} onDone={reload} />}
                            {access.canManageFinance && <AdjustmentForm studentId={id} onDone={reload} />}
                            <Link to={`/print/statement/${id}`} target="_blank">
                              <Button icon={<PrinterOutlined />}>Print statement</Button>
                            </Link>
                          </Space>
                        }
                      >
                        <Statement entries={data?.statement ?? []} />
                      </ProCard>
                    ),
                  },
                ]
              : []),
            ...(access.canResults
              ? [
                  {
                    key: 'results',
                    label: 'Results history',
                    children: (
                      <ProCard>
                        <ResultsHistory cards={data?.studentHistory ?? []} />
                      </ProCard>
                    ),
                  },
                ]
              : []),
          ]}
        />
      )}
    </PageContainer>
  );
}
