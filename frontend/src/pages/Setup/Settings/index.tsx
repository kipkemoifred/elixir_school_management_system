import {
  PageContainer,
  ProCard,
  ProForm,
  ProFormDigit,
  ProFormList,
  ProFormText,
} from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { Alert, Space, Spin } from 'antd';
import { graphql } from '@/gql';
import { runMutation } from '@/utils/api';
import { toCents, toShillings } from '@/utils/format';

const Settings = graphql(`
  query SchoolSettings {
    mySchool {
      id
      name
      code
      county
      phone
      email
      paybill
      smsSenderId
      withholdResultsOverCents
    }
    gradingBands {
      minScore
      grade
      points
      remark
    }
  }
`);

const UpdateSettings = graphql(`
  mutation UpdateSettings($input: SchoolSettingsInput!) {
    updateSchoolSettings(input: $input) {
      id
    }
  }
`);

const ReplaceBands = graphql(`
  mutation ReplaceBands($bands: [GradingBandInput!]!) {
    replaceGradingBands(bands: $bands) {
      id
    }
  }
`);

export default function SettingsPage() {
  const { data, refetch } = useQuery(Settings, { fetchPolicy: 'network-only' });
  if (!data) return <Spin style={{ display: 'block', marginTop: 80 }} />;
  const s = data.mySchool;

  return (
    <PageContainer title={`${s.name} (${s.code})`}>
      <Space direction="vertical" style={{ width: '100%' }} size="middle">
        <ProCard title="School details & payments" bordered>
          <ProForm
            initialValues={{ ...s, withholdOverKes: s.withholdResultsOverCents == null ? null : toShillings(s.withholdResultsOverCents) }}
            onFinish={async (v) => {
              await runMutation(
                UpdateSettings,
                {
                  input: {
                    name: v.name,
                    county: v.county || null,
                    phone: v.phone || null,
                    email: v.email || null,
                    paybill: v.paybill || null,
                    smsSenderId: v.smsSenderId || null,
                    withholdResultsOverCents: v.withholdOverKes == null ? null : toCents(v.withholdOverKes),
                  },
                },
                'Settings saved',
              );
              refetch();
            }}
          >
            <ProForm.Group>
              <ProFormText name="name" label="School name" width="md" rules={[{ required: true }]} />
              <ProFormText name="county" label="County" width="sm" />
              <ProFormText name="phone" label="Phone" width="sm" />
              <ProFormText name="email" label="Email" width="md" />
            </ProForm.Group>
            <ProForm.Group>
              <ProFormText
                name="paybill"
                label="M-Pesa Paybill"
                width="sm"
                tooltip="Shown on reminders and statements. Parents use the admission no. as the account."
              />
              <ProFormText
                name="smsSenderId"
                label="SMS sender ID"
                width="sm"
                tooltip="Registered with Africa's Talking, e.g. SUNRISE. Leave empty to use the default."
              />
              <ProFormDigit
                name="withholdOverKes"
                label="Withhold results if balance is over (KES)"
                width="md"
                min={0}
                tooltip="Parents with a higher balance see “results available — clear fees to view”. Leave empty to never withhold."
              />
            </ProForm.Group>
          </ProForm>
        </ProCard>

        <ProCard title="Grading" subTitle="Applied to each subject score and to the mean" bordered>
          <Alert
            style={{ marginBottom: 16 }}
            message="Defaults are the four CBC levels (EE/ME/AE/BE). Edit them to match your school's or KNEC's current scale, or use 8-4-4 grades (A, A-, B+ …)."
          />
          <ProForm
            initialValues={{ bands: data.gradingBands }}
            onFinish={async (v) => {
              await runMutation(
                ReplaceBands,
                {
                  bands: (v.bands ?? []).map((b: { minScore: number; grade: string; points: number; remark?: string }) => ({
                    minScore: b.minScore,
                    grade: b.grade,
                    points: b.points,
                    remark: b.remark || null,
                  })),
                },
                'Grading saved',
              );
              refetch();
            }}
          >
            <ProFormList name="bands" creatorButtonProps={{ creatorButtonText: 'Add band' }}>
              <ProForm.Group>
                <ProFormDigit name="minScore" label="From score" width="xs" min={0} max={100} rules={[{ required: true }]} />
                <ProFormText name="grade" label="Grade" width="xs" rules={[{ required: true }]} />
                <ProFormDigit name="points" label="Points" width="xs" min={0} rules={[{ required: true }]} />
                <ProFormText name="remark" label="Remark" width="md" />
              </ProForm.Group>
            </ProFormList>
          </ProForm>
        </ProCard>
      </Space>
    </PageContainer>
  );
}
