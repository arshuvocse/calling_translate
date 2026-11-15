namespace VoiceTranslator.Application.Abstractions;

public interface ISqlDapperRepository
{
    Task<IEnumerable<T>> QuerySpAsync<T>(string storedProcedureName, object? parameters = null, CancellationToken cancellationToken = default);
    Task<T?> QueryFirstSpAsync<T>(string storedProcedureName, object? parameters = null, CancellationToken cancellationToken = default);
    Task<int> ExecuteSpAsync(string storedProcedureName, object? parameters = null, CancellationToken cancellationToken = default);
    Task<IEnumerable<T>> QuerySqlAsync<T>(string sql, object? parameters = null, CancellationToken cancellationToken = default);
    Task<int> ExecuteSqlAsync(string sql, object? parameters = null, CancellationToken cancellationToken = default);
}
