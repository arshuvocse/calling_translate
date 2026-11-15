using System.Data;
using Dapper;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Persistence;

public sealed class SqlDapperRepository(IConfiguration configuration) : ISqlDapperRepository
{
    private readonly string _connectionString = configuration.GetConnectionString("DefaultConnection") 
        ?? "Server=104.234.134.230\\MSSQLSERVER2022;Database=SmartBazarDbmssql;User Id=amarthi1_db;Password=Shuvo**10;TrustServerCertificate=True;";

    private IDbConnection CreateConnection() => new SqlConnection(_connectionString);

    public async Task<IEnumerable<T>> QuerySpAsync<T>(string storedProcedureName, object? parameters = null, CancellationToken cancellationToken = default)
    {
        using var connection = CreateConnection();
        var command = new CommandDefinition(storedProcedureName, parameters, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken);
        return await connection.QueryAsync<T>(command);
    }

    public async Task<T?> QueryFirstSpAsync<T>(string storedProcedureName, object? parameters = null, CancellationToken cancellationToken = default)
    {
        using var connection = CreateConnection();
        var command = new CommandDefinition(storedProcedureName, parameters, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken);
        return await connection.QueryFirstOrDefaultAsync<T>(command);
    }

    public async Task<int> ExecuteSpAsync(string storedProcedureName, object? parameters = null, CancellationToken cancellationToken = default)
    {
        using var connection = CreateConnection();
        var command = new CommandDefinition(storedProcedureName, parameters, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken);
        return await connection.ExecuteAsync(command);
    }

    public async Task<IEnumerable<T>> QuerySqlAsync<T>(string sql, object? parameters = null, CancellationToken cancellationToken = default)
    {
        using var connection = CreateConnection();
        var command = new CommandDefinition(sql, parameters, cancellationToken: cancellationToken);
        return await connection.QueryAsync<T>(command);
    }

    public async Task<int> ExecuteSqlAsync(string sql, object? parameters = null, CancellationToken cancellationToken = default)
    {
        using var connection = CreateConnection();
        var command = new CommandDefinition(sql, parameters, cancellationToken: cancellationToken);
        return await connection.ExecuteAsync(command);
    }
}
