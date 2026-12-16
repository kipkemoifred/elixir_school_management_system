import { PlusOutlined } from '@ant-design/icons';
import {
  ModalForm,
  PageContainer,
  ProCard,
  ProFormCheckbox,
  ProFormDigit,
  ProFormSelect,
  ProFormText,
} from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { Button, Space, Table, Tag } from 'antd';
import { graphql } from '@/gql';
import { runMutation } from '@/utils/api';

const ClassesSetup = graphql(`
  query ClassesSetup {
    academicYears {
      id
      name
      current
    }
    gradeLevels {
      id
      name
      curriculum
      rank
      subjects {
        id
        code
      }
    }
    subjects {
      id
      code
      name
    }
    streams {
      id
      name
      gradeLevel {
        id
        name
      }
      classTeacher {
        id
        name
      }
    }
    staff {
      id
      role
      active
      user {
        id
        name
      }
    }
    teachingAssignments {
      id
      user {
        name
      }
      stream {
        name
      }
      subject {
        name
      }
    }
  }
`);

const CreateGrade = graphql(`
  mutation CreateGrade($input: GradeLevelInput!) {
    createGradeLevel(input: $input) {
      id
    }
  }
`);
const CreateSubject = graphql(`
  mutation CreateSubject($input: SubjectInput!) {
    createSubject(input: $input) {
      id
    }
  }
`);
const SetGradeSubjects = graphql(`
  mutation SetGradeSubjects($gradeLevelId: ID!, $subjectIds: [ID!]!) {
    setGradeLevelSubjects(gradeLevelId: $gradeLevelId, subjectIds: $subjectIds) {
      id
    }
  }
`);
const CreateStream = graphql(`
  mutation CreateStream($input: StreamInput!) {
    createStream(input: $input) {
      id
    }
  }
`);
const SetClassTeacher = graphql(`
  mutation SetClassTeacher($streamId: ID!, $userId: ID) {
    setClassTeacher(streamId: $streamId, userId: $userId) {
      id
    }
  }
`);
const AssignTeacher = graphql(`
  mutation AssignTeacher($input: AssignTeacherInput!) {
    assignTeacher(input: $input) {
      id
    }
  }
`);

export default function ClassesPage() {
  const { data, refetch } = useQuery(ClassesSetup, { fetchPolicy: 'network-only' });
  const currentYear = data?.academicYears.find((y) => y.current);
  const teachers = (data?.staff ?? [])
    .filter((m) => m.active && (m.role === 'teacher' || m.role === 'school_admin'))
    .map((m) => ({ value: m.user.id, label: m.user.name }));
  const subjectOptions = (data?.subjects ?? []).map((s) => ({ value: s.id, label: `${s.code} · ${s.name}` }));
  const done = (ok: unknown) => {
    refetch();
    return !!ok;
  };

  return (
    <PageContainer>
      <Space direction="vertical" style={{ width: '100%' }} size="middle">
        <ProCard
          title="Grade levels"
          bordered
          extra={
            <ModalForm
              title="New grade level"
              trigger={<Button icon={<PlusOutlined />}>Add</Button>}
              modalProps={{ destroyOnHidden: true }}
              initialValues={{ curriculum: 'cbc' }}
              onFinish={async (v) => done(await runMutation(CreateGrade, { input: { name: v.name, curriculum: v.curriculum, rank: v.rank } }, 'Added'))}
            >
              <ProFormText name="name" label="Name" placeholder="e.g. Grade 7 or Form 3" rules={[{ required: true }]} />
              <ProFormSelect name="curriculum" label="Curriculum" options={[{ value: 'cbc', label: 'CBC' }, { value: '844', label: '8-4-4' }]} />
              <ProFormDigit name="rank" label="Order" tooltip="Sort order and promotion order, e.g. 7 for Grade 7" rules={[{ required: true }]} />
            </ModalForm>
          }
        >
          <Table
            rowKey="id"
            size="small"
            pagination={false}
            dataSource={data?.gradeLevels ?? []}
            columns={[
              { title: 'Grade', dataIndex: 'name' },
              { title: 'Curriculum', render: (_, g) => (g.curriculum === 'cbc' ? 'CBC' : '8-4-4') },
              { title: 'Subjects', render: (_, g) => g.subjects.map((s) => <Tag key={s.id}>{s.code}</Tag>) },
              {
                title: '',
                render: (_, g) => (
                  <ModalForm
                    title={`Subjects taught in ${g.name}`}
                    trigger={<a>Choose subjects</a>}
                    initialValues={{ subjectIds: g.subjects.map((s) => s.id) }}
                    modalProps={{ destroyOnHidden: true }}
                    onFinish={async (v) =>
                      done(await runMutation(SetGradeSubjects, { gradeLevelId: g.id, subjectIds: v.subjectIds ?? [] }, 'Saved'))
                    }
                  >
                    <ProFormCheckbox.Group name="subjectIds" layout="vertical" options={subjectOptions} />
                  </ModalForm>
                ),
              },
            ]}
          />
        </ProCard>

        <ProCard
          title="Subjects"
          bordered
          extra={
            <ModalForm
              title="New subject"
              trigger={<Button icon={<PlusOutlined />}>Add</Button>}
              modalProps={{ destroyOnHidden: true }}
              onFinish={async (v) => done(await runMutation(CreateSubject, { input: { code: v.code, name: v.name } }, 'Added'))}
            >
              <ProFormText name="code" label="Code" placeholder="e.g. MAT" rules={[{ required: true }]} />
              <ProFormText name="name" label="Name" placeholder="e.g. Mathematics" rules={[{ required: true }]} />
            </ModalForm>
          }
        >
          <Space wrap>
            {(data?.subjects ?? []).map((s) => (
              <Tag key={s.id}>
                {s.code} · {s.name}
              </Tag>
            ))}
          </Space>
        </ProCard>

        <ProCard
          title={`Classes / streams${currentYear ? ` (${currentYear.name})` : ''}`}
          bordered
          extra={
            <ModalForm
              title="New stream"
              trigger={
                <Button icon={<PlusOutlined />} disabled={!currentYear}>
                  Add
                </Button>
              }
              modalProps={{ destroyOnHidden: true }}
              onFinish={async (v) =>
                done(
                  await runMutation(
                    CreateStream,
                    {
                      input: {
                        name: v.name,
                        gradeLevelId: v.gradeLevelId,
                        academicYearId: currentYear!.id,
                        classTeacherId: v.classTeacherId ?? null,
                      },
                    },
                    'Stream added',
                  ),
                )
              }
            >
              <ProFormSelect
                name="gradeLevelId"
                label="Grade"
                rules={[{ required: true }]}
                options={(data?.gradeLevels ?? []).map((g) => ({ value: g.id, label: g.name }))}
              />
              <ProFormText name="name" label="Stream name" placeholder="e.g. 7 East" rules={[{ required: true }]} />
              <ProFormSelect name="classTeacherId" label="Class teacher" options={teachers} />
            </ModalForm>
          }
        >
          <Table
            rowKey="id"
            size="small"
            pagination={false}
            dataSource={data?.streams ?? []}
            columns={[
              { title: 'Stream', dataIndex: 'name' },
              { title: 'Grade', render: (_, s) => s.gradeLevel.name },
              {
                title: 'Class teacher',
                render: (_, s) => (
                  <ModalForm
                    title={`Class teacher for ${s.name}`}
                    trigger={<a>{s.classTeacher?.name ?? 'Assign'}</a>}
                    initialValues={{ userId: s.classTeacher?.id }}
                    modalProps={{ destroyOnHidden: true }}
                    onFinish={async (v) =>
                      done(await runMutation(SetClassTeacher, { streamId: s.id, userId: v.userId ?? null }, 'Saved'))
                    }
                  >
                    <ProFormSelect name="userId" label="Teacher" options={teachers} />
                  </ModalForm>
                ),
              },
            ]}
          />
        </ProCard>

        <ProCard
          title="Who teaches what"
          subTitle="Teachers can only enter marks for these"
          bordered
          extra={
            <ModalForm
              title="Assign a subject teacher"
              trigger={<Button icon={<PlusOutlined />}>Assign</Button>}
              modalProps={{ destroyOnHidden: true }}
              onFinish={async (v) =>
                done(await runMutation(AssignTeacher, { input: { streamId: v.streamId, subjectId: v.subjectId, userId: v.userId } }, 'Assigned'))
              }
            >
              <ProFormSelect
                name="streamId"
                label="Stream"
                rules={[{ required: true }]}
                options={(data?.streams ?? []).map((s) => ({ value: s.id, label: s.name }))}
              />
              <ProFormSelect name="subjectId" label="Subject" rules={[{ required: true }]} options={subjectOptions} />
              <ProFormSelect name="userId" label="Teacher" rules={[{ required: true }]} options={teachers} />
            </ModalForm>
          }
        >
          <Table
            rowKey="id"
            size="small"
            pagination={false}
            dataSource={data?.teachingAssignments ?? []}
            columns={[
              { title: 'Stream', render: (_, a) => a.stream.name },
              { title: 'Subject', render: (_, a) => a.subject.name },
              { title: 'Teacher', render: (_, a) => a.user.name },
            ]}
          />
        </ProCard>
      </Space>
    </PageContainer>
  );
}
