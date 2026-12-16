import { InboxOutlined } from '@ant-design/icons';
import { PageContainer, ProCard } from '@ant-design/pro-components';
import { history } from '@umijs/max';
import { Alert, Button, Space, Steps, Table, Typography, Upload } from 'antd';
import { useState } from 'react';
import { graphql } from '@/gql';
import type { ImportStudentsMutation } from '@/gql/graphql';
import { runMutation } from '@/utils/api';

const ImportStudents = graphql(`
  mutation ImportStudents($csv: String!, $dryRun: Boolean!) {
    importStudents(csv: $csv, dryRun: $dryRun) {
      rows
      valid
      created
      errors {
        line
        messages
      }
    }
  }
`);

const TEMPLATE = [
  'admission_no,first_name,last_name,gender,date_of_birth,stream,guardian_name,guardian_phone,guardian_relationship,opening_balance',
  'SR101,Amani,Otieno,M,12/03/2013,7 East,Grace Otieno,0712345678,mother,12500',
  'SR102,Wanjiru,Kamau,F,2013-07-01,7 West,Peter Kamau,0722000111,father,0',
].join('\n');

function downloadTemplate() {
  const url = URL.createObjectURL(new Blob([TEMPLATE], { type: 'text/csv' }));
  const a = Object.assign(document.createElement('a'), { href: url, download: 'students-template.csv' });
  a.click();
  URL.revokeObjectURL(url);
}

type Result = ImportStudentsMutation['importStudents'];

export default function ImportPage() {
  const [file, setFile] = useState<{ name: string; text: string } | null>(null);
  const [check, setCheck] = useState<Result | null>(null);
  const [busy, setBusy] = useState(false);

  const run = async (dryRun: boolean) => {
    if (!file) return;
    setBusy(true);
    const data = await runMutation(ImportStudents, { csv: file.text, dryRun });
    setBusy(false);
    if (!data) return;
    setCheck(data.importStudents);
    if (!dryRun && data.importStudents.created > 0) history.push('/students');
  };

  const step = !file ? 0 : !check || check.errors.length ? 1 : 2;

  return (
    <PageContainer
      title="Import students"
      content="Bring in a whole school from Excel: save the sheet as CSV, check it, then import. Nothing is saved unless every row is valid."
    >
      <ProCard>
        <Steps current={step} items={[{ title: 'Choose file' }, { title: 'Check' }, { title: 'Import' }]} style={{ marginBottom: 24 }} />
        <Space direction="vertical" style={{ width: '100%' }} size="large">
          <Typography.Paragraph>
            Columns: <Typography.Text code>admission_no, first_name, last_name, stream</Typography.Text> (required) and{' '}
            <Typography.Text code>gender, date_of_birth, guardian_name, guardian_phone, guardian_relationship, opening_balance</Typography.Text>.
            The stream must match a class in the current year, e.g. “7 East”. Opening balance is in KES (negative = credit).{' '}
            <a onClick={downloadTemplate}>Download a template</a>.
          </Typography.Paragraph>

          <Upload.Dragger
            accept=".csv,text/csv"
            maxCount={1}
            showUploadList={false}
            beforeUpload={async (f) => {
              setFile({ name: f.name, text: await f.text() });
              setCheck(null);
              return false;
            }}
          >
            <p className="ant-upload-drag-icon">
              <InboxOutlined />
            </p>
            <p>{file ? `Selected: ${file.name}` : 'Click or drop a .csv file here'}</p>
            <p className="ant-upload-hint">In Excel: File → Save As → CSV UTF-8</p>
          </Upload.Dragger>

          <Space>
            <Button disabled={!file} loading={busy && !check} onClick={() => run(true)}>
              Check file
            </Button>
            <Button
              type="primary"
              disabled={!check || check.errors.length > 0 || check.valid === 0}
              loading={busy && !!check}
              onClick={() => run(false)}
            >
              Import {check?.valid ?? ''} students
            </Button>
          </Space>

          {check && check.errors.length === 0 && (
            <Alert type="success" showIcon message={`All ${check.rows} rows are valid and ready to import.`} />
          )}
          {check && check.errors.length > 0 && (
            <>
              <Alert
                type="error"
                showIcon
                message={`${check.errors.length} of ${check.rows} rows need fixing. Correct them in Excel and choose the file again.`}
              />
              <Table
                rowKey="line"
                size="small"
                pagination={false}
                dataSource={check.errors}
                columns={[
                  { title: 'Line', dataIndex: 'line', width: 80 },
                  { title: 'Problem', render: (_, e) => e.messages.join('; ') },
                ]}
              />
            </>
          )}
        </Space>
      </ProCard>
    </PageContainer>
  );
}
