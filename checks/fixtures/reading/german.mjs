// A deliberately small third language. No predicate names, book paths or
// field positions. Both participants are singular in these paradigms.
const personal={
  sie:{nominative:'sie',dative:'ihr'},
  er:{nominative:'er',dative:'ihm'},
  es:{nominative:'es',dative:'ihm'}
};
const relative={
  sie:{nominative:'die',accusative:'die'},
  er:{nominative:'der',accusative:'den'},
  es:{nominative:'das',accusative:'das'}
};

function distinguish(table,referent,competitor,form) {
  if (!['nominative','accusative','dative'].includes(form)) return;
  const a=table[referent.subject]?.[form],b=table[competitor.subject]?.[form];
  if (a && b && a!==b) return a;
}

export const german={
  split:true,
  opening:text=>text,
  relative({actor,theme,verb,cases}) {
    const object=distinguish(relative,theme,actor,cases?.theme);
    const subject=distinguish(personal,actor,theme,cases?.actor);
    if (object && subject) return {before:', ',object,subject,verb,after:', '};
  },
  resume:(noun,other)=>distinguish(personal,noun,other,'nominative'),
  predicate({full,end},forms) {
    if (!full.startsWith('ist ') || !Array.isArray(forms.adjectives)) return;
    const adjective=full.slice(4);
    if (forms.adjectives.includes(adjective)) return adjective+(end?' ist':'');
  }
};
