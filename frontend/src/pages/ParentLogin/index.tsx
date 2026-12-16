import { MobileOutlined, NumberOutlined } from '@ant-design/icons';
import { LoginForm, ProFormText } from '@ant-design/pro-components';
import { Link } from '@umijs/max';
import { Alert, Button } from 'antd';
import { useState } from 'react';
import { client } from '@/apollo/client';
import { signIn } from '@/auth';
import { graphql } from '@/gql';
import { errorText } from '@/utils/api';
import styles from '../Login/index.less';

const RequestOtp = graphql(`
  mutation RequestOtp($phone: String!) {
    requestOtp(phone: $phone)
  }
`);

const VerifyOtp = graphql(`
  mutation VerifyOtp($phone: String!, $code: String!) {
    verifyOtp(phone: $phone, code: $code) {
      accessToken
      refreshToken
      expiresIn
    }
  }
`);

export default function ParentLoginPage() {
  const [phone, setPhone] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const sendCode = async (value: string) => {
    setError(null);
    try {
      await client.mutate({ mutation: RequestOtp, variables: { phone: value } });
      setPhone(value);
    } catch (e) {
      setError(errorText(e));
    }
  };

  return (
    <div className={styles.page}>
      <LoginForm
        title="Parent portal"
        subTitle={
          phone
            ? `If ${phone} is registered with the school, a 6-digit code is on its way by SMS.`
            : "Enter the phone number you gave the school. We'll text you a login code."
        }
        submitter={{ searchConfig: { submitText: phone ? 'Log in' : 'Send code' } }}
        onFinish={async (values: { phone?: string; code?: string }) => {
          if (!phone) return sendCode(values.phone ?? '');
          setError(null);
          try {
            const { data } = await client.mutate({
              mutation: VerifyOtp,
              variables: { phone, code: values.code ?? '' },
            });
            if (data) signIn(data.verifyOtp, '/portal');
          } catch (e) {
            setError(errorText(e));
          }
        }}
      >
        {error && <Alert type="error" showIcon message={error} style={{ marginBottom: 24 }} />}
        {!phone ? (
          <ProFormText
            name="phone"
            fieldProps={{ size: 'large', prefix: <MobileOutlined />, inputMode: 'tel' }}
            placeholder="e.g. 0712 345 678"
            rules={[{ required: true, message: 'Enter your phone number' }]}
          />
        ) : (
          <>
            <ProFormText
              name="code"
              fieldProps={{
                size: 'large',
                prefix: <NumberOutlined />,
                inputMode: 'numeric',
                maxLength: 6,
                autoComplete: 'one-time-code',
              }}
              placeholder="6-digit code"
              rules={[{ required: true, len: 6, message: 'Enter the 6-digit code' }]}
            />
            <Button type="link" style={{ padding: 0, marginBottom: 16 }} onClick={() => setPhone(null)}>
              Use a different number
            </Button>
          </>
        )}
        <div style={{ marginBottom: 24, textAlign: 'right' }}>
          <Link to="/login">Staff login →</Link>
        </div>
      </LoginForm>
    </div>
  );
}
