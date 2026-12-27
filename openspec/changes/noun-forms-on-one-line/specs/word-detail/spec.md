## RENAMED Requirements

- FROM: `### Requirement: Noun and adjective forms in a table`
- TO: `### Requirement: Adjective forms in a table`

## MODIFIED Requirements

### Requirement: Adjective forms in a table
For an adjective, "Forme" SHALL show its forms in a table by number and, when the dictionary gives it, gender.

#### Scenario: Four forms
- **WHEN** the panel of an adjective with masculine and feminine, singular and plural forms is open on "Forme"
- **THEN** the four forms are shown in rows for gender and columns for number

## ADDED Requirements

### Requirement: Noun forms on one line
For a noun, "Forme" SHALL show the singular and the plural of a gender on one line, separated by a comma, without a table or headings. The line SHALL start at the left edge of the panel's content, and SHALL wrap rather than be cut off at large text sizes. A noun with masculine and feminine forms, or with both genders in the dictionary, SHALL have one line for each gender, the masculine first. When the dictionary gives several plurals for a gender, they SHALL all be shown, separated by a slash.

When the dictionary gives only one of the two forms for a gender, that form SHALL be shown alone, and the app SHALL NOT make up the other. When the dictionary marks the plural as invariable, the word itself SHALL be shown as the plural, and the marker SHALL NOT be shown.

#### Scenario: One gender
- **WHEN** the panel of *radice* is open on "Forme"
- **THEN** it shows "la radice, le radici"

#### Scenario: Masculine and feminine forms
- **WHEN** the panel of *gatto* is open on "Forme"
- **THEN** it shows "il gatto, i gatti" and, on the next line, "la gatta, le gatte"

#### Scenario: Both genders in the dictionary
- **WHEN** the panel of *cantante* is open on "Forme"
- **THEN** it shows "il cantante, i cantanti" and, on the next line, "la cantante, le cantanti"

#### Scenario: Missing form
- **WHEN** the dictionary gives *signori* and *signora* for *signore*, but no feminine plural
- **THEN** the panel shows "il signore, i signori" and, on the next line, "la signora"

#### Scenario: Invariable noun
- **WHEN** the dictionary gives *inv* as the plural of *swahili*, and no gender
- **THEN** the panel shows "swahili, swahili"

#### Scenario: Two plurals
- **WHEN** the dictionary gives *bracci* and *braccia* as plurals of *braccio*
- **THEN** the panel shows "il braccio, i bracci / le braccia"

### Requirement: Articles of noun forms
Each noun form whose gender is known SHALL be shown with the definite article that fits its gender, its number and its spelling. When the dictionary gives no gender for a form or its noun, the form SHALL be shown without an article, and the app SHALL NOT guess the gender from the ending. The plural in *-a* of a masculine noun in *-o* SHALL have the article *le*.

#### Scenario: Spelling
- **WHEN** the forms of *studente*, *amico*, *isola* and *iena* are shown
- **THEN** they begin with "lo studente, gli studenti", "l'amico, gli amici", "l'isola, le isole" and "la iena, le iene"

#### Scenario: No gender
- **WHEN** the dictionary gives *bottiglia* a plural but no gender
- **THEN** the panel shows "bottiglia, bottiglie"

#### Scenario: Plural that changes gender
- **WHEN** the forms of *uovo* are shown
- **THEN** the panel shows "l'uovo, le uova"
