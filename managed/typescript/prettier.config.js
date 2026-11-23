/**
 * The settings of Prettier, the same in every TypeScript project, as typescript.md describes: the
 * layout is not the project's to set, so it has no configuration of Prettier of its own.
 *
 * Every setting an .editorconfig could change is given, since Prettier takes from one what its
 * configuration leaves open.
 *
 * @module
 */

export default {
  printWidth: 100,
  tabWidth: 2,
  useTabs: false,
  singleQuote: false,
  endOfLine: "lf",
};
