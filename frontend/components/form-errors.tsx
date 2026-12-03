export function FormErrors({ errors }: { errors: string[] | undefined }) {
  if (!errors?.length) return null;

  return (
    <ul className="errors" role="alert">
      {errors.map((message) => (
        <li key={message}>{message}</li>
      ))}
    </ul>
  );
}
