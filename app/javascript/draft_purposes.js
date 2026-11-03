const normalized = (value) => String(value ?? "").replace(/\r\n?/g, "\n");

// Multipart forms use CRLF for textarea line breaks; FormData in the browser uses LF.
export function matchDraftPurposes(submitted, saved) {
  const available = saved.filter((purpose) => purpose.id);
  const matches = submitted.map((field) => {
    const index = available.findIndex((purpose) => String(purpose.id) === String(field.id));
    return index < 0 ? null : available.splice(index, 1)[0];
  });
  return submitted.map((field, index) => {
    if (matches[index]) return matches[index];
    const match = available.findIndex((purpose) => normalized(purpose.description) === normalized(field.description));
    return match < 0 ? null : available.splice(match, 1)[0];
  });
}
