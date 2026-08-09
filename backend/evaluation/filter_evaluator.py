from __future__ import annotations

from dataclasses import asdict, dataclass, field
from decimal import Decimal, InvalidOperation
from typing import Any, Iterable

import sqlglot
import sqlglot.expressions as exp

from backend.core.sql_dialect import RENDER_DIALECT, parse_one_sql


DEFAULT_BUSINESS_ENUM_MAPPINGS: dict[str, dict[Any, Any]] = {
    "platform": {"android": 1, "ios": 2},
}


@dataclass(frozen=True)
class FilterCondition:
    field: str
    operator: str
    values: tuple[Any, ...]
    alternatives: bool = False

    def as_dict(self) -> dict[str, Any]:
        return asdict(self)


@dataclass
class FilterEvaluationResult:
    matched_filters: list[dict[str, Any]] = field(default_factory=list)
    missing_filters: list[dict[str, Any]] = field(default_factory=list)
    wrong_filters: list[dict[str, Any]] = field(default_factory=list)
    parse_error: str | None = None

    @property
    def passed(self) -> bool:
        return not self.parse_error and not self.missing_filters and not self.wrong_filters


class FilterEvaluator:
    """Compare expected filters with WHERE predicates extracted from SQLGlot AST."""

    def __init__(self, enum_mappings: dict[str, dict[Any, Any]] | None = None) -> None:
        mappings = enum_mappings if enum_mappings is not None else DEFAULT_BUSINESS_ENUM_MAPPINGS
        self.enum_mappings = {
            self._normalize_field(field): {
                self._normalize_scalar_raw(source): self._normalize_scalar_raw(target)
                for source, target in values.items()
            }
            for field, values in mappings.items()
        }

    def evaluate(self, sql: str, expected_filters: dict[str, Any]) -> FilterEvaluationResult:
        expected = self._expected_conditions(expected_filters)
        try:
            actual = self.extract(sql)
        except Exception as exc:
            return FilterEvaluationResult(
                missing_filters=[condition.as_dict() for condition in expected],
                parse_error=str(exc)[:240],
            )

        result = FilterEvaluationResult()
        for expected_condition in expected:
            same_field = [item for item in actual if item.field == expected_condition.field]
            match = next(
                (item for item in same_field if self._matches(expected_condition, item)),
                None,
            )
            if match:
                result.matched_filters.append({
                    "expected": expected_condition.as_dict(),
                    "actual": match.as_dict(),
                })
            elif same_field:
                result.wrong_filters.append({
                    "expected": expected_condition.as_dict(),
                    "actual": [item.as_dict() for item in same_field],
                })
            else:
                result.missing_filters.append(expected_condition.as_dict())
        return result

    def extract(self, sql: str) -> list[FilterCondition]:
        tree = parse_one_sql(sql, error_level=sqlglot.ErrorLevel.RAISE)
        conditions: list[FilterCondition] = []
        for where in tree.find_all(exp.Where):
            for predicate in self._conjunctive_predicates(where.this):
                parsed = self._parse_predicate(predicate)
                if parsed:
                    conditions.append(parsed)
        return conditions

    def _conjunctive_predicates(self, node: exp.Expression) -> Iterable[exp.Expression]:
        if isinstance(node, exp.And):
            yield from self._conjunctive_predicates(node.left)
            yield from self._conjunctive_predicates(node.right)
        elif not isinstance(node, exp.Or):
            # OR predicates cannot safely prove that a required filter always applies.
            yield node

    def _parse_predicate(self, node: exp.Expression) -> FilterCondition | None:
        binary_operators = {
            exp.EQ: "=", exp.GTE: ">=", exp.LTE: "<=", exp.GT: ">", exp.LT: "<",
        }
        for expression_type, operator in binary_operators.items():
            if isinstance(node, expression_type):
                field = self._column_name(node.left)
                value_expression = node.right
                if field is None:
                    field = self._column_name(node.right)
                    value_expression = node.left
                    operator = {">=": "<=", "<=": ">=", ">": "<", "<": ">"}.get(operator, operator)
                if field is None:
                    return None
                return FilterCondition(field, operator, (self._normalize_expression(field, value_expression),))
        if isinstance(node, exp.In):
            field = self._column_name(node.this)
            if field is None or node.args.get("query") is not None:
                return None
            values = tuple(self._normalize_expression(field, value) for value in node.expressions)
            return FilterCondition(field, "IN", values)
        if isinstance(node, exp.Between):
            field = self._column_name(node.this)
            if field is None:
                return None
            return FilterCondition(field, "BETWEEN", (
                self._normalize_expression(field, node.args["low"]),
                self._normalize_expression(field, node.args["high"]),
            ))
        return None

    def _expected_conditions(self, filters: dict[str, Any]) -> list[FilterCondition]:
        conditions: list[FilterCondition] = []
        for raw_field, specification in filters.items():
            field = self._normalize_field(raw_field)
            if isinstance(specification, dict):
                if "values" in specification:
                    values = tuple(self._normalize_value(field, value) for value in specification["values"])
                    conditions.append(FilterCondition(field, "=", values, alternatives=True))
                    continue
                for raw_operator, raw_values in specification.items():
                    operator = str(raw_operator).strip().upper()
                    values = raw_values if isinstance(raw_values, (list, tuple, set)) else [raw_values]
                    conditions.append(FilterCondition(
                        field, operator,
                        tuple(self._normalize_value(field, value) for value in values),
                    ))
            else:
                conditions.append(FilterCondition(field, "=", (self._normalize_value(field, specification),)))
        return conditions

    @staticmethod
    def _matches(expected: FilterCondition, actual: FilterCondition) -> bool:
        if expected.operator != actual.operator:
            return False
        if expected.alternatives:
            return len(actual.values) == 1 and actual.values[0] in expected.values
        if expected.operator == "IN":
            return set(expected.values) == set(actual.values)
        return expected.values == actual.values

    @staticmethod
    def _column_name(expression: exp.Expression) -> str | None:
        return expression.name.lower() if isinstance(expression, exp.Column) else None

    def _normalize_expression(self, field: str, expression: exp.Expression) -> Any:
        while isinstance(expression, (exp.Cast, exp.Paren)):
            expression = expression.this
        if isinstance(expression, exp.Literal):
            value: Any = expression.this
            if not expression.is_string:
                value = self._normalize_number(value)
            return self._normalize_value(field, value)
        if isinstance(expression, exp.Boolean):
            return self._normalize_value(field, bool(expression.this))
        if isinstance(expression, exp.Null):
            return None
        return self._normalize_value(field, expression.sql(dialect=RENDER_DIALECT))

    def _normalize_value(self, field: str, value: Any) -> Any:
        normalized = self._normalize_scalar_raw(value)
        return self.enum_mappings.get(field, {}).get(normalized, normalized)

    @staticmethod
    def _normalize_field(field: Any) -> str:
        return str(field).strip().strip("`").lower()

    @classmethod
    def _normalize_scalar_raw(cls, value: Any) -> Any:
        if isinstance(value, str):
            stripped = value.strip().strip("'\"").lower()
            number = cls._normalize_number(stripped)
            return number if not isinstance(number, str) else stripped
        return value

    @staticmethod
    def _normalize_number(value: Any) -> Any:
        try:
            number = Decimal(str(value))
        except (InvalidOperation, ValueError):
            return value
        return int(number) if number == number.to_integral() else float(number)
