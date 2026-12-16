import { Link } from '@umijs/max';
import { Empty, Progress, Table, Tag } from 'antd';
type Card = {
  id: string;
  mean: number;
  meanGrade: string;
  position: number;
  outOf: number;
  exam: { name: string; status: string; term: { label: string } };
  stream: { name: string };
};

/** Every exam a student has sat, oldest first, with the change from the previous one. */
export default function ResultsHistory({ cards }: { cards: Card[] }) {
  if (!cards.length) return <Empty description="No results yet" />;

  return (
    <Table<Card>
      rowKey="id"
      size="small"
      pagination={false}
      dataSource={cards}
      columns={[
        { title: 'Term', render: (_, c) => c.exam.term.label },
        { title: 'Exam', render: (_, c) => c.exam.name },
        { title: 'Class', render: (_, c) => c.stream.name },
        {
          title: 'Mean',
          render: (_, c) => <Progress percent={c.mean} size="small" format={(p) => `${p}%`} style={{ width: 140 }} />,
        },
        { title: 'Grade', render: (_, c) => <Tag color="blue">{c.meanGrade}</Tag> },
        { title: 'Position', render: (_, c) => `${c.position} / ${c.outOf}` },
        {
          title: 'Change',
          render: (_, c, i) => {
            if (i === 0) return '—';
            const diff = Math.round((c.mean - cards[i - 1].mean) * 10) / 10;
            return <span style={{ color: diff >= 0 ? '#389e0d' : '#cf1322' }}>{diff >= 0 ? `▲ ${diff}` : `▼ ${-diff}`}</span>;
          },
        },
        {
          title: '',
          render: (_, c) =>
            c.exam.status === 'published' || c.exam.status === 'draft' ? (
              <Link to={`/print/report-card/${c.id}`} target="_blank">
                Report card
              </Link>
            ) : null,
        },
      ]}
    />
  );
}
