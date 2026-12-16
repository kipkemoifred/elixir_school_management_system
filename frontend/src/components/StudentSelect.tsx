import { ProFormSelect } from '@ant-design/pro-components';
import { StudentSearchQuery } from '@/queries';
import { fetchQuery } from '@/utils/api';

/** Searchable student picker (by name or admission number). */
export default function StudentSelect({ name = 'studentId', label = 'Student' }: { name?: string; label?: string }) {
  return (
    <ProFormSelect
      name={name}
      label={label}
      showSearch
      debounceTime={300}
      rules={[{ required: true, message: 'Choose a student' }]}
      placeholder="Type a name or admission number"
      request={async ({ keyWords }) => {
        const data = await fetchQuery(StudentSearchQuery, { search: keyWords || null });
        return data.students.entries.map((s) => ({
          value: s.id,
          label: `${s.admissionNo} · ${s.fullName}${s.currentStream ? ` (${s.currentStream.name})` : ''}`,
        }));
      }}
    />
  );
}
