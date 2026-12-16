# HTTP: precedence of preconditions

- Citation: R. Fielding, Ed., M. Nottingham, Ed., J. Reschke, Ed., "HTTP Semantics", STD 97, RFC 9110, June 2022, Section 13.2.2 "Precedence of Preconditions"
- Source: https://www.rfc-editor.org/rfc/rfc9110.txt
- Version: RFC 9110, June 2022 (Internet Engineering Task Force, Standards Track, STD 97); plain-text edition with printed line breaks rejoined and runs of spaces reduced to one
- Retrieved: 2026-12-16
- Reuse: IETF RFC, reproduced under the IETF Trust Legal Provisions

## 13.2.2. Precedence of Preconditions

When more than one conditional request header field is present in a request, the order in which the fields are evaluated becomes important. In practice, the fields defined in this document are consistently implemented in a single, logical order, since "lost update" preconditions have more strict requirements than cache validation, a validated cache is more efficient than a partial response, and entity tags are presumed to be more accurate than date validators.

A recipient cache or origin server MUST evaluate the request preconditions defined by this specification in the following order:

1. When recipient is the origin server and If-Match is present, evaluate the If-Match precondition:

   * if true, continue to step 3

   * if false, respond 412 (Precondition Failed) unless it can be determined that the state-changing request has already succeeded (see Section 13.1.1)

2. When recipient is the origin server, If-Match is not present, and If-Unmodified-Since is present, evaluate the If-Unmodified-Since precondition:

   * if true, continue to step 3

   * if false, respond 412 (Precondition Failed) unless it can be determined that the state-changing request has already succeeded (see Section 13.1.4)

3. When If-None-Match is present, evaluate the If-None-Match precondition:

   * if true, continue to step 5

   * if false for GET/HEAD, respond 304 (Not Modified)

   * if false for other methods, respond 412 (Precondition Failed)

4. When the method is GET or HEAD, If-None-Match is not present, and If-Modified-Since is present, evaluate the If-Modified-Since precondition:

   * if true, continue to step 5

   * if false, respond 304 (Not Modified)

5. When the method is GET and both Range and If-Range are present, evaluate the If-Range precondition:

   * if true and the Range is applicable to the selected representation, respond 206 (Partial Content)

   * otherwise, ignore the Range header field and respond 200 (OK)

6. Otherwise,

   * perform the requested method and respond according to its success or failure.

Any extension to HTTP that defines additional conditional request header fields ought to define the order for evaluating such fields in relation to those defined in this document and other conditionals that might be found in practice.
