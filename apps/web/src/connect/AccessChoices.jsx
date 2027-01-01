/** What a connected AI may do (docs/CONNECT_AI.md §3). */
const accessChoices = [
  {
    value: 'edit',
    label: 'Look, add and change',
    hint: 'It can also fix things you saved. It can never delete them.',
  },
  {
    value: 'add',
    label: 'Look and add',
    hint: 'It can save new things and tick routines.',
  },
  {
    value: 'read',
    label: 'Only look',
    hint: 'It can answer questions. It saves nothing.',
  },
];
export const accessLabel = (value) =>
  accessChoices.find((choice) => choice.value === value)?.label ?? value;

export default function AccessChoices({ value, onChange }) {
  return (
    <fieldset className="connect-access">
      <legend>What may it do?</legend>
      {accessChoices.map((choice) => (
        <label key={choice.value} data-checked={value === choice.value}>
          <input
            type="radio"
            name="access"
            value={choice.value}
            checked={value === choice.value}
            onChange={() => onChange(choice.value)}
          />
          <span>
            <b>{choice.label}</b>
            <small>{choice.hint}</small>
          </span>
        </label>
      ))}
    </fieldset>
  );
}
