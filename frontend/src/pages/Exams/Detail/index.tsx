import { ModalForm, PageContainer, ProCard, ProFormTextArea } from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { Link, useAccess, useParams, useSearchParams } from '@umijs/max';
import { Alert, Button, Empty, InputNumber, message, Popconfirm, Select, Space, Table, Tabs, Tag } from 'antd';
import { useEffect, useMemo, useState } from 'react';
import { graphql } from '@/gql';
import { runMutation } from '@/utils/api';

const ExamDetail = graphql(`
  query ExamDetail($id: ID!) {
    exam(id: $id) {
      id
      name
      status
      term {
        label
        academicYear {
          id
        }
      }
    }
    subjects {
      id
      code
      name
    }
  }
`);

const ExamStreams = graphql(`
  query ExamStreams($yearId: ID) {
    streams(academicYearId: $yearId) {
      id
      name
      classTeacher {
        id
      }
    }
  }
`);

const MyAssignments = graphql(`
  query MyAssignments {
    teachingAssignments(mine: true) {
      stream {
        id
      }
      subject {
        id
      }
    }
  }
`);

const MarksSheet = graphql(`
  query MarksSheet($examId: ID!, $streamId: ID!, $subjectId: ID!) {
    marksSheet(examId: $examId, streamId: $streamId, subjectId: $subjectId) {
      locked
      rows {
        score
        student {
          id
          admissionNo
          fullName
        }
      }
    }
  }
`);

const EnterMarks = graphql(`
  mutation EnterMarks($input: EnterMarksInput!) {
    enterMarks(input: $input) {
      locked
    }
  }
`);

const StreamResults = graphql(`
  query StreamResults($examId: ID!, $streamId: ID!) {
    streamResults(examId: $examId, streamId: $streamId) {
      total
      mean
      meanGrade
      position
      outOf
      student {
        id
        admissionNo
        fullName
      }
      subjects {
        subjectId
        code
        score
        grade
      }
    }
  }
`);

const ReportCards = graphql(`
  query ReportCards($examId: ID!, $streamId: ID) {
    reportCards(examId: $examId, streamId: $streamId) {
      id
      mean
      meanGrade
      position
      outOf
      classTeacherRemark
      headTeacherRemark
      student {
        id
        admissionNo
        fullName
      }
    }
  }
`);

const Generate = graphql(`
  mutation GenerateReportCards($examId: ID!) {
    generateReportCards(examId: $examId)
  }
`);

const Publish = graphql(`
  mutation PublishExam($examId: ID!) {
    publishExam(examId: $examId) {
      id
      status
    }
  }
`);

const UpdateRemarks = graphql(`
  mutation UpdateRemarks($id: ID!, $input: RemarksInput!) {
    updateRemarks(id: $id, input: $input) {
      id
      classTeacherRemark
      headTeacherRemark
    }
  }
`);

function MarksEntry({ examId, streams, subjects }: { examId: string; streams: { id: string; name: string }[]; subjects: { id: string; name: string }[] }) {
  const [params] = useSearchParams();
  const [streamId, setStreamId] = useState<string | undefined>(params.get('stream') ?? undefined);
  const [subjectId, setSubjectId] = useState<string | undefined>(params.get('subject') ?? undefined);
  const [scores, setScores] = useState<Record<string, number | null>>({});
  const [saving, setSaving] = useState(false);

  const sheet = useQuery(MarksSheet, {
    variables: { examId, streamId: streamId ?? '', subjectId: subjectId ?? '' },
    skip: !streamId || !subjectId,
    fetchPolicy: 'network-only',
  });

  useEffect(() => {
    const rows = sheet.data?.marksSheet.rows ?? [];
    setScores(Object.fromEntries(rows.map((r) => [r.student.id, r.score ?? null])));
  }, [sheet.data]);

  const locked = sheet.data?.marksSheet.locked;
  const rows = sheet.data?.marksSheet.rows ?? [];
  const dirty = rows.some((r) => (r.score ?? null) !== (scores[r.student.id] ?? null));

  const save = async () => {
    if (!streamId || !subjectId) return;
    setSaving(true);
    await runMutation(
      EnterMarks,
      {
        input: {
          examId,
          streamId,
          subjectId,
          scores: rows.map((r) => ({ studentId: r.student.id, score: scores[r.student.id] ?? null })),
        },
      },
      'Marks saved',
    );
    setSaving(false);
    sheet.refetch();
  };

  return (
    <ProCard>
      <Space wrap style={{ marginBottom: 16 }}>
        <Select placeholder="Class" style={{ width: 160 }} value={streamId} onChange={setStreamId} options={streams.map((s) => ({ value: s.id, label: s.name }))} />
        <Select placeholder="Subject" style={{ width: 220 }} value={subjectId} onChange={setSubjectId} options={subjects.map((s) => ({ value: s.id, label: s.name }))} />
        <Button type="primary" onClick={save} loading={saving} disabled={!dirty || locked}>
          Save marks
        </Button>
        {dirty && <Tag color="orange">Unsaved changes</Tag>}
      </Space>
      {sheet.error && <Alert type="error" showIcon message={sheet.error.message} style={{ marginBottom: 16 }} />}
      {locked && <Alert type="info" showIcon message="Results are published, so these marks are locked." style={{ marginBottom: 16 }} />}
      {!streamId || !subjectId ? (
        <Empty description="Choose a class and subject" />
      ) : (
        <Table
          rowKey={(r) => r.student.id}
          size="small"
          loading={sheet.loading}
          pagination={false}
          dataSource={rows}
          columns={[
            { title: 'Adm. no.', render: (_, r) => r.student.admissionNo, width: 110 },
            { title: 'Student', render: (_, r) => r.student.fullName },
            {
              title: 'Score (0–100)',
              width: 160,
              render: (_, r, i) => (
                <InputNumber
                  min={0}
                  max={100}
                  precision={0}
                  disabled={locked}
                  value={scores[r.student.id] ?? null}
                  onChange={(v) => setScores((s) => ({ ...s, [r.student.id]: v }))}
                  onPressEnter={() => (document.querySelectorAll<HTMLInputElement>('.marks-input input')[i + 1])?.focus()}
                  className="marks-input"
                />
              ),
            },
          ]}
        />
      )}
    </ProCard>
  );
}

function Results({ examId, streams }: { examId: string; streams: { id: string; name: string }[] }) {
  const [streamId, setStreamId] = useState<string | undefined>(streams[0]?.id);
  useEffect(() => setStreamId((s) => s ?? streams[0]?.id), [streams]);
  const { data, loading, error } = useQuery(StreamResults, {
    variables: { examId, streamId: streamId ?? '' },
    skip: !streamId,
    fetchPolicy: 'network-only',
  });
  const rows = [...(data?.streamResults ?? [])].sort((a, b) => a.position - b.position);
  const subjectCols = rows[0]?.subjects ?? [];

  return (
    <ProCard>
      <Select style={{ width: 160, marginBottom: 16 }} value={streamId} onChange={setStreamId} options={streams.map((s) => ({ value: s.id, label: s.name }))} />
      {error && <Alert type="error" message={error.message} />}
      <Table
        rowKey={(r) => r.student.id}
        size="small"
        loading={loading}
        pagination={false}
        scroll={{ x: true }}
        dataSource={rows}
        columns={[
          { title: 'Pos', dataIndex: 'position', width: 60, fixed: 'left' },
          { title: 'Student', fixed: 'left', render: (_, r) => <Link to={`/students/${r.student.id}`}>{r.student.fullName}</Link> },
          ...subjectCols.map((sc, idx) => ({
            title: sc.code,
            key: sc.subjectId,
            render: (_: unknown, r: (typeof rows)[number]) => {
              const s = r.subjects[idx];
              return s.score === null || s.score === undefined ? '—' : `${s.score} ${s.grade ?? ''}`;
            },
          })),
          { title: 'Total', dataIndex: 'total' },
          { title: 'Mean', render: (_, r) => `${r.mean}%` },
          { title: 'Grade', render: (_, r) => <Tag color="blue">{r.meanGrade}</Tag> },
        ]}
      />
    </ProCard>
  );
}

function ReportCardsTab({ examId, published, streams, canManage }: { examId: string; published: boolean; streams: { id: string; name: string }[]; canManage: boolean }) {
  const access = useAccess();
  const [streamId, setStreamId] = useState<string | undefined>(streams[0]?.id);
  useEffect(() => setStreamId((s) => s ?? streams[0]?.id), [streams]);
  const { data, refetch, loading } = useQuery(ReportCards, {
    variables: { examId, streamId: streamId ?? null },
    fetchPolicy: 'network-only',
  });
  const cards = data?.reportCards ?? [];

  return (
    <ProCard>
      <Space wrap style={{ marginBottom: 16 }}>
        <Select style={{ width: 160 }} value={streamId} onChange={setStreamId} options={streams.map((s) => ({ value: s.id, label: s.name }))} />
        {canManage && !published && (
          <Button
            onClick={async () => {
              const d = await runMutation(Generate, { examId });
              if (d) {
                message.success(`${d.generateReportCards} report cards generated. Add remarks, then publish.`);
              }
              refetch();
            }}
          >
            Generate report cards
          </Button>
        )}
      </Space>
      {cards.length === 0 ? (
        <Empty description={published ? 'No report cards' : 'Not generated yet. Enter marks, then click “Generate report cards”.'} />
      ) : (
        <Table
          rowKey="id"
          size="small"
          loading={loading}
          pagination={false}
          dataSource={cards}
          columns={[
            { title: 'Pos', render: (_, c) => `${c.position}/${c.outOf}`, width: 70 },
            { title: 'Student', render: (_, c) => c.student.fullName },
            { title: 'Mean', render: (_, c) => `${c.mean}% ${c.meanGrade}` },
            { title: 'Class teacher remark', dataIndex: 'classTeacherRemark', ellipsis: true },
            { title: 'Head teacher remark', dataIndex: 'headTeacherRemark', ellipsis: true },
            {
              title: '',
              render: (_, c) => (
                <Space>
                  <ModalForm
                    title={`Remarks — ${c.student.fullName}`}
                    trigger={<a>Remarks</a>}
                    initialValues={c}
                    modalProps={{ destroyOnHidden: true }}
                    onFinish={async (v) => {
                      const input = access.canManageExams
                        ? { classTeacherRemark: v.classTeacherRemark, headTeacherRemark: v.headTeacherRemark }
                        : { classTeacherRemark: v.classTeacherRemark };
                      const ok = await runMutation(UpdateRemarks, { id: c.id, input }, 'Remarks saved');
                      return !!ok;
                    }}
                  >
                    <ProFormTextArea name="classTeacherRemark" label="Class teacher" />
                    {access.canManageExams && <ProFormTextArea name="headTeacherRemark" label="Head teacher" />}
                  </ModalForm>
                  <Link to={`/print/report-card/${c.id}`} target="_blank">
                    Print
                  </Link>
                </Space>
              ),
            },
          ]}
        />
      )}
    </ProCard>
  );
}

export default function ExamDetailPage() {
  const { id = '' } = useParams();
  const access = useAccess();
  const { data, refetch } = useQuery(ExamDetail, { variables: { id } });
  const exam = data?.exam;
  const streamsQ = useQuery(ExamStreams, { variables: { yearId: exam?.term.academicYear.id }, skip: !exam });
  const mine = useQuery(MyAssignments, { skip: access.canManageExams || !access.canMarks });

  const allStreams = streamsQ.data?.streams ?? [];
  const allSubjects = data?.subjects ?? [];

  // Teachers only see the streams and subjects they teach.
  const { streams, subjects } = useMemo(() => {
    if (access.canManageExams || !mine.data) return { streams: allStreams, subjects: allSubjects };
    const a = mine.data.teachingAssignments;
    return {
      streams: allStreams.filter((s) => a.some((x) => x.stream.id === s.id)),
      subjects: allSubjects.filter((s) => a.some((x) => x.subject.id === s.id)),
    };
  }, [access.canManageExams, mine.data, allStreams, allSubjects]);

  const published = exam?.status === 'published';

  return (
    <PageContainer
      title={exam ? `${exam.name} — ${exam.term.label}` : 'Exam'}
      tags={exam ? <Tag color={published ? 'green' : 'orange'}>{published ? 'Published' : 'Draft'}</Tag> : undefined}
      extra={
        access.canManageExams &&
        !published && (
          <Popconfirm
            title="Publish results?"
            description="Marks lock, report cards become visible to parents, and each parent gets an SMS."
            onConfirm={async () => {
              await runMutation(Publish, { examId: id }, 'Results published and parents notified');
              refetch();
            }}
          >
            <Button type="primary">Publish results</Button>
          </Popconfirm>
        )
      }
    >
      {exam && (
        <Tabs
          items={[
            ...(access.canMarks
              ? [{ key: 'marks', label: 'Enter marks', children: <MarksEntry examId={id} streams={streams} subjects={subjects} /> }]
              : []),
            ...(access.canResults ? [{ key: 'results', label: 'Results', children: <Results examId={id} streams={allStreams} /> }] : []),
            ...(access.canResults
              ? [
                  {
                    key: 'cards',
                    label: 'Report cards',
                    children: (
                      <ReportCardsTab
                        examId={id}
                        published={published}
                        streams={allStreams}
                        canManage={access.canManageExams}
                      />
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
