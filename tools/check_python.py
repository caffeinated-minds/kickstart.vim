"""Syntax-only checker. Standard library only; never import the checked module."""
import json
import sys
import tokenize
import warnings


def main():
    filename = sys.argv[1]
    try:
        # Respect Python encoding cookies and the UTF-8 BOM.
        with tokenize.open(filename) as source:
            text = source.read()
        with warnings.catch_warnings():
            warnings.simplefilter("ignore", SyntaxWarning)
            compile(text, filename, "exec", dont_inherit=True)
    except SyntaxError as error:
        print(json.dumps({
            "filename": filename,
            "lnum": error.lineno or 1,
            "col": error.offset or 1,
            "message": error.msg,
        }))
        return 1
    except (OSError, UnicodeError, ValueError) as error:
        print(json.dumps({
            "filename": filename, "lnum": 1, "col": 1,
            "message": str(error),
        }))
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
